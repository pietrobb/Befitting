import Foundation

// Prenesené z MotionMachine.kt. Zmenu správania treba spraviť na oboch miestach aj v ich testoch.

enum State: String { case idle = "IDLE", candidate = "CANDIDATE", recording = "RECORDING", paused = "PAUSED" }

/// ask: trasa spustená tlačidlom „Idem von“ neopustila okolie začiatku, rozhodne používateľ (P12).
/// unplaced: chýbala poloha z GPS, takže nemožno tvrdiť, že sa chodilo doma, ani ukázať trasu.
enum TrackKind: String { case walk = "WALK", indoor = "INDOOR", ask = "ASK", unplaced = "UNPLACED" }

/// Čím sa používateľ pohybuje. Všetko okrem chôdze sa vyberá ručne a pohyb sa pozná z GPS, nie z krokov.
enum Sport: String {
  case walk = "WALK", bike = "BIKE", scooter = "SCOOTER", skates = "SKATES", other = "OTHER"

  var bySteps: Bool { self == .walk }

  /// Nad túto rýchlosť v minútovom priemere ide o auto.
  var maxMps: Double {
    switch self {
    case .walk: return 2.5
    case .bike: return 20
    case .scooter, .skates, .other: return 12
    }
  }

  static func of(_ name: String?) -> Sport { name.flatMap(Sport.init) ?? .walk }
}

struct Fix: Equatable {
  let timeMs: Int64
  let lat: Double
  let lon: Double
  let accuracyM: Double
  let altitudeM: Double?
  let speedMps: Double?

  func distance(to o: Fix) -> Double { distanceM(lat, lon, o.lat, o.lon) }
}

/// Stav rozbehnutého záznamu prečítaný zo súboru po páde alebo reštarte.
struct Snapshot {
  let startMs: Int64
  let manual: Bool
  let home: HomeRadius
  let lastMotionMs: Int64
  let sport: Sport
}

enum Effect: Equatable {
  case stateChanged(timeMs: Int64, state: State, reason: String)
  case trackBegin(startMs: Int64, manual: Bool, sport: Sport)
  case trackPoint(Fix)
  /// Približná poloha z Wi-Fi a mobilných sietí. Nepatrí do trasy ani do kilometrov.
  case trackRough(Fix)
  case trackPressure(timeMs: Int64, hPa: Double)
  case trackSteps(timeMs: Int64, count: Int)
  case trackEnd(endMs: Int64, kind: TrackKind, reason: String)
}

func distanceM(_ aLat: Double, _ aLon: Double, _ bLat: Double, _ bLon: Double) -> Double {
  func rad(_ d: Double) -> Double { d * .pi / 180 }
  let a = sin(rad(bLat - aLat) / 2)
  let b = sin(rad(bLon - aLon) / 2)
  let h = a * a + cos(rad(aLat)) * cos(rad(bLat)) * b * b
  return 2 * 6_371_000 * asin(min(h, 1).squareRoot())
}

/// Sleduje, či sa používateľ vzdialil od začiatku (P12). Tri body po sebe odfiltrujú skok GPS v budove.
///
/// Začiatok určí prvá poloha, aj približná z Wi-Fi: tá býva k dispozícii skôr než GPS. Opustenie domu
/// však potvrdí len GPS, približná poloha po čase bez GPS prezradí iba to, že doma sa nechodilo.
final class HomeRadius {
  static let radiusM = 50.0
  static let maxRoughM = 60.0
  private static let gpsFreshMs: Int64 = 60_000
  private static let maxOnFootMps = 5.0

  private(set) var start: Fix?
  private(set) var leftMs: Int64?
  private(set) var roughLeftMs: Int64?
  private(set) var firstGpsMs: Int64?

  private var roughStart = false
  private var lastGpsMs: Int64?
  private var beyond = 0
  private var roughBeyond = 0

  func add(_ fix: Fix) {
    if fix.accuracyM > MotionMachine.maxAccuracyM { return }
    if start == nil || roughStart && firstGpsMs == nil && !reachable(start!, fix) {
      start = fix
      roughStart = false
    }
    if firstGpsMs == nil { firstGpsMs = fix.timeMs }
    lastGpsMs = fix.timeMs
    roughBeyond = 0
    beyond = isBeyond(fix, 0) ? beyond + 1 : 0
    if beyond >= 3 && leftMs == nil { leftMs = fix.timeMs }
  }

  func addRough(_ fix: Fix) {
    if fix.accuracyM > Self.maxRoughM { return }
    if start == nil {
      start = fix
      roughStart = true
    }
    if let last = lastGpsMs, fix.timeMs - last < Self.gpsFreshMs { return }
    roughBeyond = isBeyond(fix, fix.accuracyM) ? roughBeyond + 1 : 0
    if roughBeyond >= 3 && roughLeftMs == nil { roughLeftMs = fix.timeMs }
  }

  private func isBeyond(_ fix: Fix, _ slackM: Double) -> Bool {
    guard let s = start else { return false }
    return s.distance(to: fix) >= Self.radiusM + slackM + (roughStart ? s.accuracyM : 0)
  }

  /// Presťahovaný router sa hlási zo starej adresy. Kam by sa pešo nedalo dôjsť, tam začiatok nebol.
  private func reachable(_ from: Fix, _ to: Fix) -> Bool {
    from.distance(to: to) <= Self.radiusM + from.accuracyM + to.accuracyM
      + Double(to.timeMs - from.timeMs) / 1000 * Self.maxOnFootMps
  }
}

/// Stavy sledovania pohybu zo špecifikácie, bez závislosti na iOS.
///
/// Za pohyb sa považujú kroky, nie zmena polohy. Preto jazda ani skákanie GPS záznam nepredĺžia.
/// Výnimkou je ručne zvolený [Sport] bez krokov, napríklad bicykel: tam rozhoduje posun podľa GPS.
/// Časy sú v milisekundách a nesmú sa vracať; volať z jedného vlákna.
final class MotionMachine {
  static let maxAccuracyM = 30.0
  static let pauseMs: Int64 = 5 * 60_000
  static let endMs: Int64 = 10 * 60_000
  static let minRollM = 50.0
  private static let confirmMs: Int64 = 2 * 60_000
  private static let falseAlarmMs: Int64 = 60_000
  private static let windowMs: Int64 = 60_000
  private static let minCandidateSteps = 60
  private static let minStepsPerM = 0.35

  private(set) var state = State.idle

  /// GPS a barometer majú bežať. Bez krokov by sa pokračovanie po pauze inak než z GPS nezistilo.
  var sensorsWanted: Bool {
    state == .candidate || state == .recording || state == .paused && !sport.bySteps
  }

  private let hasSteps: Bool
  private var stepWindow: [(timeMs: Int64, count: Int)] = []
  private var fixWindow: [Fix] = []
  private var pending: [Effect] = []
  private var home = HomeRadius()
  private var startMs: Int64 = 0
  private var manual = false
  private var sport = Sport.walk
  private var lastMotionMs: Int64 = 0
  private var candidateSteps = 0
  private var vehicleHits = 0
  private var rollingHits = 0
  private var ignoreStepsUntilMs: Int64 = 0

  init(hasSteps: Bool = true) { self.hasSteps = hasSteps }

  func onWalkingHint(_ t: Int64) -> [Effect] { state == .idle ? enterCandidate(t, "system") : [] }

  func onVehicleHint(_ t: Int64) -> [Effect] {
    state == .idle || !sport.bySteps || walkingNow(t) ? [] : leaveByVehicle(t)
  }

  func onManualStart(_ t: Int64, _ with: Sport = .walk) -> [Effect] {
    if state == .recording || state == .paused { return [] }
    if state == .idle || !with.bySteps { reset(t) }
    manual = true
    sport = with
    lastMotionMs = t
    return beginRecording(t, "user")
  }

  func onManualStop(_ t: Int64) -> [Effect] {
    switch state {
    case .idle: return []
    case .candidate: return goIdle(t, "user")
    case .recording: return finish(t, t, "user")
    case .paused: return finish(t, lastMotionMs, "user")
    }
  }

  func onSteps(_ t: Int64, _ count: Int) -> [Effect] {
    stepWindow.append((t, count))
    stepWindow.removeAll { $0.timeMs < t - Self.windowMs }
    if walkingNow(t) { lastMotionMs = t }
    let steps = Effect.trackSteps(timeMs: t, count: count)
    switch state {
    case .idle:
      return t >= ignoreStepsUntilMs && stepsSince(t - 30_000) >= 20 ? enterCandidate(t, "steps") : []
    case .candidate:
      candidateSteps += count
      pending.append(steps)
      return confirmCandidate(t)
    case .recording:
      return [steps]
    case .paused:
      guard walkingNow(t) else { return [steps] }
      fixWindow.removeAll()
      return [steps] + changeState(t, .recording, "steps")
    }
  }

  func onFix(_ fix: Fix) -> [Effect] {
    guard sensorsWanted else { return [] }
    let t = fix.timeMs
    var out: [Effect] = []
    if state == .candidate { pending.append(.trackPoint(fix)) } else { out = [.trackPoint(fix)] }
    if fix.accuracyM > Self.maxAccuracyM { return out }
    home.add(fix)
    fixWindow.append(fix)
    fixWindow.removeAll { $0.timeMs < t - Self.windowMs }
    vehicleHits = looksLikeVehicle() ? vehicleHits + 1 : 0
    if vehicleHits >= 3 { return out + leaveByVehicle(t) }
    if !sport.bySteps { return out + roll(t) }
    return out + confirmCandidate(t)
  }

  func onRoughFix(_ fix: Fix) -> [Effect] {
    // Systém môže najprv vrátiť staršiu zapamätanú polohu, ešte spred cesty autom.
    if !sensorsWanted || fix.timeMs < startMs - Self.windowMs { return [] }
    home.addRough(fix)
    if state != .candidate { return [.trackRough(fix)] }
    pending.append(.trackRough(fix))
    return []
  }

  func onPressure(_ t: Int64, _ hPa: Double) -> [Effect] {
    let p = Effect.trackPressure(timeMs: t, hPa: hPa)
    switch state {
    case .candidate:
      pending.append(p)
      return []
    case .recording: return [p]
    case .paused: return sport.bySteps ? [] : [p]
    case .idle: return []
    }
  }

  func onTick(_ t: Int64) -> [Effect] {
    if state == .candidate {
      let lastStep = max(startMs, stepWindow.last?.timeMs ?? 0)
      return t - lastStep >= Self.falseAlarmMs ? goIdle(t, "false_alarm") : confirmCandidate(t)
    }
    if !hasSteps && sport.bySteps || state == .idle { return [] }
    let quiet = t - lastMotionMs
    if quiet >= Self.endMs { return finish(t, lastMotionMs, "still") }
    if quiet >= Self.pauseMs && state == .recording { return changeState(t, .paused, "still") }
    return []
  }

  func restore(_ s: Snapshot, _ now: Int64) -> [Effect] {
    reset(s.startMs)
    manual = s.manual
    sport = s.sport
    home = s.home
    lastMotionMs = s.lastMotionMs
    state = .recording
    return now - lastMotionMs >= Self.endMs
      ? finish(now, lastMotionMs, "interrupted")
      : changeState(now, .recording, "restored")
  }

  private func stepsSince(_ t: Int64) -> Int { stepWindow.reduce(0) { $1.timeMs > t ? $0 + $1.count : $0 } }

  private func walkingNow(_ t: Int64) -> Bool { stepsSince(t - 30_000) >= 10 }

  private func reset(_ t: Int64) {
    startMs = t
    lastMotionMs = t
    manual = false
    sport = .walk
    candidateSteps = 0
    vehicleHits = 0
    rollingHits = 0
    pending.removeAll()
    fixWindow.removeAll()
    home = HomeRadius()
  }

  private func enterCandidate(_ t: Int64, _ reason: String) -> [Effect] {
    reset(t)
    return changeState(t, .candidate, reason)
  }

  private func confirmCandidate(_ t: Int64) -> [Effect] {
    if state != .candidate || candidateSteps < Self.minCandidateSteps { return [] }
    var farEnough = false
    if let s = home.start, let last = fixWindow.last {
      let d = s.distance(to: last)
      farEnough = d >= 100 && Double(candidateSteps) >= d * Self.minStepsPerM
    }
    // Kto po minúte chôdze zastal, tomu sa záznam nesmie začať až postojačky.
    let longEnough = t - startMs >= Self.confirmMs && walkingNow(t)
    return longEnough || farEnough ? beginRecording(t, "confirmed") : []
  }

  private func beginRecording(_ t: Int64, _ reason: String) -> [Effect] {
    let out =
      [.trackBegin(startMs: startMs, manual: manual, sport: sport)] + pending
      + changeState(t, .recording, reason)
    pending.removeAll()
    return out
  }

  /// Posun za poslednú minútu predĺži záznam bez krokov. Tri body po sebe odfiltrujú skok GPS.
  private func roll(_ t: Int64) -> [Effect] {
    rollingHits = fixWindow.first!.distance(to: fixWindow.last!) >= Self.minRollM ? rollingHits + 1 : 0
    if rollingHits < 3 { return [] }
    lastMotionMs = t
    return state == .paused ? changeState(t, .recording, "moving") : []
  }

  /// Rýchly presun s príliš málo krokmi na meter. Chôdza má asi 1,3 kroku na meter, beh 0,5 až 1,
  /// auto nulu. Berie sa vzdušná vzdialenosť za poslednú minútu.
  private func looksLikeVehicle() -> Bool {
    if !hasSteps && sport.bySteps { return false }
    let a = fixWindow.first!
    let b = fixWindow.last!
    let sec = Double(b.timeMs - a.timeMs) / 1000
    if sec < 30 { return false }
    let d = a.distance(to: b)
    return d / sec > sport.maxMps
      && (!sport.bySteps || Double(stepsSince(a.timeMs)) < d * Self.minStepsPerM)
  }

  private func leaveByVehicle(_ t: Int64) -> [Effect] {
    ignoreStepsUntilMs = t + 60_000
    if state == .candidate { return goIdle(t, "vehicle") }
    // Ak telefón hlási kroky aj počas jazdy (bicykel), koniec je na začiatku posúdenej minúty.
    let stillStepping = t - lastMotionMs < 15_000
    let end = stillStepping ? fixWindow.first?.timeMs ?? t : lastMotionMs
    return finish(t, max(end, startMs), "vehicle")
  }

  private func finish(_ t: Int64, _ endMs: Int64, _ reason: String) -> [Effect] {
    // Poloha, ktorá prišla až po dochodení, o chôdzi nič nehovorí.
    func before(_ ms: Int64?) -> Bool { ms.map { $0 <= endMs } ?? false }
    let kind: TrackKind
    if before(home.leftMs) {
      kind = .walk
    } else if manual && before(home.firstGpsMs) {
      kind = .ask
    } else if manual || !before(home.start?.timeMs) || before(home.roughLeftMs) {
      kind = .unplaced
    } else {
      kind = .indoor
    }
    return [.trackEnd(endMs: endMs, kind: kind, reason: reason)] + goIdle(t, reason)
  }

  private func goIdle(_ t: Int64, _ reason: String) -> [Effect] {
    pending.removeAll()
    fixWindow.removeAll()
    stepWindow.removeAll()
    return changeState(t, .idle, reason)
  }

  private func changeState(_ t: Int64, _ s: State, _ reason: String) -> [Effect] {
    state = s
    return [.stateChanged(timeMs: t, state: s, reason: reason)]
  }
}
