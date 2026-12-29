import CoreLocation
import CoreMotion
import UIKit

/// Spája senzory telefónu so stavovým automatom a zapisuje trasu, náprotivok TrackingService.kt.
///
/// iPhone nemá službu, ktorá by bežala stále. Počas záznamu drží appku hore poloha. V pokoji appka spí a
/// systém ju zobudí, keď telefón opustí okolie, kde naposledy stál, alebo sa posunie asi o 500 m. Začiatok
/// chôdze sa vtedy dopočíta z krokov, ktoré si telefón pamätá.
/// Všetko beží na hlavnom vlákne, automat ani súbor preto nepotrebujú zámky. Len nedokončenú trasu hľadá
/// pri štarte TrackStore mimo neho.
final class Tracker: NSObject, CLLocationManagerDelegate {
  static let shared = Tracker()

  private static let tick: TimeInterval = 5
  private static let flushMs: Int64 = 15_000
  private static let gpsPeriodMs: Int64 = 5_000
  private static let homeRegion = "miesto pokoja"

  let store = TrackStore(Tracking.tracks)
  private(set) var steps = StepDays.load()
  var state: State { machine.state }

  private var machine = MotionMachine(hasSteps: Tracker.hasSteps)

  /// Presná poloha počas záznamu.
  private let route = CLLocationManager()

  /// Zobudenie z pokoja.
  private let wake = CLLocationManager()
  private let pedometer = Pedometer()
  private let history = Pedometer()
  private let altimeter = CMAltimeter()

  private var guarded: CLLocation?
  private var timer: Timer?
  private var sensorsOn = false
  private var holding = false
  private var checking = false

  /// Od štartu, kým nie je jasné, či pokračuje prerušený záznam. Dovtedy sa nový začať nesmie.
  private var resuming = false
  private var afterResume: [() -> Void] = []
  private var starting: ((Bool) -> Void)?
  private var startingSport = Sport.walk
  private var countedSteps = 0
  private var countedUntilMs: Int64 = 0
  private var sensorsSinceMs: Int64 = 0
  private var lastFixMs: Int64 = 0
  private var lastPressureMs: Int64 = 0
  private var lastFlushMs: Int64 = 0
  private var lastStepsRefresh = Date.distantPast

  private static var hasSteps: Bool {
    Pedometer.available && Pedometer.status != .denied
      && Pedometer.status != .restricted
  }

  // Čas, ktorý sa počas záznamu nevráti ani pri zmene hodín v telefóne. Beží aj v spánku.
  private var clockOffsetMs = Tracker.wallMs() - Tracker.uptimeMs()
  private static func uptimeMs() -> Int64 { Int64(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) / 1_000_000) }
  private static func wallMs() -> Int64 { Int64(Date().timeIntervalSince1970 * 1000) }
  private func now() -> Int64 { Self.uptimeMs() + clockOffsetMs }

  /// Čas udalosti zo senzora na našich hodinách.
  private func ms(_ date: Date) -> Int64 { now() + Int64(date.timeIntervalSinceNow * 1000) }
  private func date(_ ms: Int64) -> Date { Date(timeIntervalSinceNow: Double(ms - now()) / 1000) }

  // MARK: Zapnutie

  var enabled: Bool { UserDefaults.standard.bool(forKey: "tracking.enabled") }

  func setEnabled(_ on: Bool) {
    UserDefaults.standard.set(on, forKey: "tracking.enabled")
    Diag.log("enabled", "\(on)")
    arm()
  }

  /// Volá sa pri každom spustení procesu, aj keď ho na pozadí spustil systém.
  func launched(byLocation: Bool) {
    route.delegate = self
    wake.delegate = self
    route.activityType = .fitness
    route.pausesLocationUpdatesAutomatically = false
    Diag.log("launch", byLocation ? "location" : "user")
    resuming = true
    let job = UIApplication.shared.beginBackgroundTask()
    store.resume { [self] s in
      if let s { restore(s) } else { resumed() }
      UIApplication.shared.endBackgroundTask(job)
    }
  }

  private func resumed() {
    resuming = false
    arm()
    let waiting = afterResume
    afterResume = []
    waiting.forEach { $0() }
  }

  /// Zapne rozpoznávanie. Bezpečné volať opakovane.
  func arm() {
    if resuming { return }  // Zavolá ju resumed().
    if enabled || state != .idle {
      // Aj počas záznamu: po páde appky ju systém pri ďalšom posune spustí znova.
      if CLLocationManager.significantLocationChangeMonitoringAvailable() {
        wake.startMonitoringSignificantLocationChanges()
      }
    } else {
      wake.stopMonitoringSignificantLocationChanges()
      for r in wake.monitoredRegions { wake.stopMonitoring(for: r) }
      guarded = nil
    }
    syncHardware()
    if enabled { check("arm") }
  }

  /// Bez obnovovania na pozadí systém appku pri posune nezobudí. V úspornom režime ho vypína sám a dočasne.
  var blocked: String? {
    let off = UIApplication.shared.backgroundRefreshStatus == .denied && !ProcessInfo.processInfo.isLowPowerModeEnabled
    return enabled && off ? "Background App Refresh" : nil
  }

  // MARK: Idem von

  func goOut(_ sport: Sport, _ done: @escaping (Bool) -> Void) {
    if resuming { return afterResume.append { self.goOut(sport, done) } }
    if route.authorizationStatus == .notDetermined {
      starting?(false)
      starting = done
      startingSport = sport
      route.requestWhenInUseAuthorization()
      return
    }
    if Pedometer.available, Pedometer.status == .notDetermined {
      // Kto kroky nepovolí, tomu sa záznam bez nich nesmie sám pozastaviť, preto treba odpoveď vopred.
      history.count(from: Date(timeIntervalSinceNow: -60), to: Date()) { _ in self.begin(sport, done) }
      return
    }
    begin(sport, done)
  }

  private func begin(_ sport: Sport, _ done: (Bool) -> Void) {
    let allowed = [.authorizedAlways, .authorizedWhenInUse].contains(route.authorizationStatus)
    guard allowed || Pedometer.status == .authorized else { return done(false) }
    if state == .idle { machine = MotionMachine(hasSteps: Self.hasSteps) }
    handle(machine.onManualStart(now(), sport))
    done(true)
  }

  func stop() {
    if resuming { return afterResume.append { self.stop() } }
    handle(machine.onManualStop(now()))
  }

  // MARK: Automat

  /// Kedy sa uzavrela posledná trasa, prežije aj ukončenie appky.
  private var lastEndMs: Int64 {
    get { Int64(UserDefaults.standard.integer(forKey: "tracking.lastEnd")) }
    set { UserDefaults.standard.set(newValue, forKey: "tracking.lastEnd") }
  }

  private func handle(_ effects: [Effect]) {
    var changed = false
    for e in effects {
      store.apply(e)
      switch e {
      case .stateChanged(_, let state, let reason):
        changed = true
        Diag.log("state", "\(state.rawValue) \(reason)")
      case .trackEnd(_, let kind, let reason):
        Diag.log("track_end", "\(kind.rawValue) \(reason)")
        lastEndMs = now()
      default: break
      }
    }
    if changed { syncHardware() }
  }

  /// Zosúladí polohu, barometer, krokomer a budenie so stavom automatu.
  private func syncHardware() {
    let wanted = machine.sensorsWanted
    if wanted && !sensorsOn {
      sensorsSinceMs = now()
      lastFixMs = 0
      if CMAltimeter.isRelativeAltitudeAvailable() {
        altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, _ in
          if let data { self?.pressed(data) }
        }
      }
    } else if !wanted && sensorsOn {
      altimeter.stopRelativeAltitudeUpdates()
    }
    sensorsOn = wanted

    if state == .idle {
      release()
      timer?.invalidate()
      timer = nil
      clockOffsetMs = Self.wallMs() - Self.uptimeMs()
    } else {
      hold(precise: wanted)
      if timer == nil {
        timer = .scheduledTimer(withTimeInterval: Self.tick, repeats: true) { [weak self] _ in self?.ticked() }
        timer?.tolerance = 1
      }
    }
    watchSteps()
  }

  /// Kým beží poloha, systém appku neuspí. V pauze stačí hrubá: trvá najviac 5 minút, GPS netreba,
  /// ale bez behu na pozadí by sa záznam neuzavrel ani by nepokračoval.
  private func hold(precise: Bool) {
    route.desiredAccuracy = precise ? kCLLocationAccuracyBest : kCLLocationAccuracyThreeKilometers
    route.distanceFilter = precise ? kCLDistanceFilterNone : 3000
    if holding { return }
    holding = true
    route.allowsBackgroundLocationUpdates = true
    route.showsBackgroundLocationIndicator = true
    route.startUpdatingLocation()
  }

  private func release() {
    guard holding else { return }
    holding = false
    if enabled, let l = route.location { guardPlace(l) }
    route.stopUpdatingLocation()
    route.allowsBackgroundLocationUpdates = false
  }

  private func ticked() {
    let t = now()
    handle(machine.onTick(t))
    if t - lastFlushMs >= Self.flushMs {
      lastFlushMs = t
      store.flush()
    }
  }

  // MARK: Kroky

  private var watching = false

  private func watchSteps() {
    let wanted = Pedometer.available && (enabled || state != .idle)
    if wanted == watching { return }
    watching = wanted
    guard wanted else { return pedometer.stop() }
    let from = Date()
    countedSteps = 0
    countedUntilMs = ms(from)
    pedometer.follow(from: from) { [weak self] heard in
      guard let self, watching else { return }
      if let heard {
        stepped(heard.total, ms(heard.until))
      } else {
        watching = false  // Povolenie ešte chýba, skúsi sa pri ďalšom zosúladení.
      }
    }
  }

  private func stepped(_ total: Int, _ t: Int64) {
    let fresh = total - countedSteps
    let from = countedUntilMs
    countedSteps = total
    countedUntilMs = max(from, t)
    guard fresh > 0 else { return }
    lastStepsRefresh = .distantPast
    // Po zobudení príde všetko naraz. Kde sa chôdza začala, zistí check() z minútových súčtov.
    if t - from > 60_000 && state == .idle { return check("steps") }
    handle(machine.onSteps(min(t, now()), fresh))
  }

  /// Obnoví kroky dní. Obrazovka sa pýta každú sekundu, systém stačí raz za 10 sekúnd.
  func refreshSteps(_ done: @escaping () -> Void) {
    guard enabled, Pedometer.status == .authorized, Pedometer.available,
      Date().timeIntervalSince(lastStepsRefresh) > 10
    else { return done() }
    let first = lastStepsRefresh == .distantPast
    lastStepsRefresh = Date()
    let all = steps.windows(now: Date())
    let group = DispatchGroup()
    // Staršie dni sa už nemenia, stačí ich prejsť, keď pribudli kroky.
    for w in first ? all : Array(all.suffix(1)) {
      group.enter()
      history.count(from: w.from, to: w.to) { n in
        if let n { self.steps.record(w.day, n) }
        group.leave()
      }
    }
    group.notify(queue: .main) {
      self.steps.save()
      done()
    }
  }

  func forgetSteps() {
    steps.forget()
    steps.save()
  }

  /// Kroky po minútach od [from] doteraz.
  private func recall(from: Int64, _ done: @escaping (WalkHistory) -> Void) {
    let minutes = max(0, Int((now() - from) / WalkHistory.minuteMs))
    guard minutes > 0, Pedometer.available, Pedometer.status == .authorized else {
      return done(WalkHistory(startMs: from, perMinute: []))
    }
    var counts = [Int](repeating: 0, count: minutes)
    let group = DispatchGroup()
    for i in 0..<minutes {
      let start = from + Int64(i) * WalkHistory.minuteMs
      group.enter()
      history.count(from: date(start), to: date(start + WalkHistory.minuteMs)) { n in
        counts[i] = n ?? 0
        group.leave()
      }
    }
    group.notify(queue: .main) { done(WalkHistory(startMs: from, perMinute: counts)) }
  }

  /// Zistí, či sa práve kráča, a ak áno, začne záznam od začiatku chôdze.
  private func check(_ why: String) {
    guard enabled, state == .idle, !checking, !resuming else { return }
    checking = true
    // Po zobudení na pozadí dá systém appke len pár sekúnd, otázka na kroky sa do nich musí zmestiť.
    let job = UIApplication.shared.beginBackgroundTask()
    recall(from: WalkHistory.searchFrom(now: now(), lastEndMs: lastEndMs)) { [self] h in
      checking = false
      if state == .idle, h.walkStartMs != nil {
        Diag.log("recalled", why)
        machine = MotionMachine(hasSteps: Self.hasSteps)
        handle(machine.replay(h))
      }
      UIApplication.shared.endBackgroundTask(job)
    }
  }

  /// Záznam prerušený pádom alebo ukončením appky.
  private func restore(_ s: Snapshot) {
    let job = UIApplication.shared.beginBackgroundTask()
    // Pred odpoveďou krokomera nech už appku drží hore poloha.
    hold(precise: true)
    recall(from: min(s.lastMotionMs, now())) { [self] h in
      machine = MotionMachine(hasSteps: Self.hasSteps)
      handle(machine.restore(s, history: h, now: now()))
      resumed()
      UIApplication.shared.endBackgroundTask(job)
    }
  }

  // MARK: Barometer a poloha

  private func pressed(_ data: CMAltitudeData) {
    let t = now()
    if t - lastPressureMs < 950 { return }
    lastPressureMs = t
    handle(machine.onPressure(t, data.pressure.doubleValue * 10))  // kPa na hPa
  }

  /// Nastraží zobudenie, keď telefón opustí okolie miesta, kde teraz stojí. Počas záznamu sa okolie posúva
  /// s ním: keby appku niečo ukončilo, systém ju po stovke metrov spustí a záznam pokračuje.
  private func guardPlace(_ l: CLLocation) {
    if let old = guarded, state != .idle, old.distance(from: l) < 50 { return }
    guard enabled || state != .idle, wake.authorizationStatus == .authorizedAlways, l.horizontalAccuracy >= 0,
      CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self)
    else { return }
    let radius = min(max(100, l.horizontalAccuracy), wake.maximumRegionMonitoringDistance)
    let region = CLCircularRegion(center: l.coordinate, radius: radius, identifier: Self.homeRegion)
    region.notifyOnEntry = false
    guarded = l
    wake.startMonitoring(for: region)  // Rovnaké meno nahradí predošlé miesto.
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    if manager === wake {
      if state == .idle, let l = locations.last { guardPlace(l) }
      return check("moved")
    }
    for l in locations where l.horizontalAccuracy >= 0 {
      let t = ms(l.timestamp)
      // Prvá býva zapamätaná z minulosti, ďalšie chodia každú sekundu.
      if t < sensorsSinceMs || t - lastFixMs < Self.gpsPeriodMs - 500 { continue }
      if lastFixMs == 0 { Diag.log("first_fix", "\(Int(l.horizontalAccuracy)) m") }
      lastFixMs = t
      guardPlace(l)
      let fix = Fix(
        timeMs: t, lat: l.coordinate.latitude, lon: l.coordinate.longitude, accuracyM: l.horizontalAccuracy,
        altitudeM: l.verticalAccuracy > 0 ? l.altitude : nil, speedMps: l.speed >= 0 ? l.speed : nil)
      // iPhone nepovie, či ide o GPS alebo o Wi-Fi a vysielače. Nepresná poloha sa preto berie ako približná.
      handle(fix.accuracyM <= MotionMachine.maxAccuracyM ? machine.onFix(fix) : machine.onRoughFix(fix))
    }
  }

  func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) { check("left") }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    // Bez signálu systém skúša ďalej sám.
    if (error as? CLError)?.code == .locationUnknown { return }
    Diag.log("gps_error", "\(error)")
  }

  func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
    Diag.log("region_error", "\(error)")
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    guard manager === route else { return }
    if manager.authorizationStatus == .notDetermined { return }
    if let done = starting {
      starting = nil
      goOut(startingSport, done)
    }
    if enabled { arm() }
  }
}
