import CoreMotion

/// Krokomer telefónu. Odpovede chodia na hlavné vlákno.
///
/// Simulátor krokomer nemá. Testy mu preto môžu predpísať vymyslenú chôdzu, v telefóne táto časť nie je.
final class Pedometer {
  #if targetEnvironment(simulator)
    /// Začiatok a koniec vymyslenej chôdze v sekundách od roku 1970, 100 krokov za minútu.
    private static var walk: (from: Double, to: Double)? {
      let p = UserDefaults.standard.string(forKey: "fakeWalk")?.split(separator: "-").compactMap { Double($0) }
      return p?.count == 2 ? (p![0], p![1]) : nil
    }
    static var available: Bool { walk != nil }
    static var status: CMAuthorizationStatus { walk != nil ? .authorized : .notDetermined }
    private var timer: Timer?

    func count(from: Date, to: Date, _ done: @escaping (Int?) -> Void) {
      let steps = Self.steps(from, to)
      DispatchQueue.main.async { done(steps) }
    }

    func follow(from: Date, _ heard: @escaping ((total: Int, until: Date)?) -> Void) {
      timer = .scheduledTimer(withTimeInterval: 3, repeats: true) { _ in heard((Self.steps(from, Date()), Date())) }
    }

    func stop() { timer?.invalidate() }

    private static func steps(_ from: Date, _ to: Date) -> Int {
      guard let walk else { return 0 }
      let seconds = min(to.timeIntervalSince1970, walk.to) - max(from.timeIntervalSince1970, walk.from)
      return Int(max(0, seconds) * 100 / 60)
    }
  #else
    static var available: Bool { CMPedometer.isStepCountingAvailable() }
    static var status: CMAuthorizationStatus { CMPedometer.authorizationStatus() }
    private let pedometer = CMPedometer()

    /// Prvá otázka vyvolá aj systémovú otázku na povolenie, odpoveď príde až po nej.
    func count(from: Date, to: Date, _ done: @escaping (Int?) -> Void) {
      pedometer.queryPedometerData(from: from, to: to) { data, _ in
        DispatchQueue.main.async { done(data?.numberOfSteps.intValue) }
      }
    }

    /// Súčet krokov od [from], `nil` = krokomer sa nedá použiť.
    func follow(from: Date, _ heard: @escaping ((total: Int, until: Date)?) -> Void) {
      pedometer.startUpdates(from: from) { data, _ in
        DispatchQueue.main.async { heard(data.map { ($0.numberOfSteps.intValue, $0.endDate) }) }
      }
    }

    func stop() { pedometer.stopUpdates() }
  #endif
}
