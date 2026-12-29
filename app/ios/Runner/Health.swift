import Flutter
import HealthKit
import UIKit

/// Deň údajov: krokov a tepu od 4:00 ako v jadre, noc od 18:00 predošlého dňa patrí dňu, keď sa človek zobudil.
struct ShiftedDay {
  static let active = ShiftedDay(shift: 0, hour: DayKey.endHour)
  static let night = ShiftedDay(shift: -1, hour: 18)

  let shift: Int
  let hour: Int

  /// Začiatok dňa RRRR-MM-DD, posunutého o [plus] dní.
  func start(_ day: String, plus: Int = 0, _ timeZone: TimeZone = .current) -> Date {
    let p = day.split(separator: "-").map { Int($0)! }
    var c = Calendar(identifier: .gregorian)
    c.timeZone = timeZone
    return c.date(from: DateComponents(year: p[0], month: p[1], day: p[2] + shift + plus, hour: hour))!
  }

  /// Dni od [from] po [to] vrátane.
  func days(_ from: String, _ to: String, _ timeZone: TimeZone = .current) -> [(day: String, time: DateInterval)] {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = timeZone
    let last = Self.active.start(to, timeZone)
    return (0...).lazy.map { (n: $0, start: Self.active.start(from, plus: $0, timeZone)) }.prefix { $0.start <= last }
      .map { n, active in
        (DayKey.of(active, c), DateInterval(start: start(from, plus: n, timeZone), end: start(from, plus: n + 1, timeZone)))
      }
  }
}

enum Sleep {
  /// Minúty spánku v [night]. Telefón a hodinky zapisujú tú istú noc každý po svojom, preto sa prekryté úseky rátajú
  /// raz a čas, keď niektorý z nich videl bdenie, sa neráta.
  static func minutes(asleep: [DateInterval], awake: [DateInterval], in night: DateInterval) -> Int? {
    let minutes = Int(((length(asleep + awake, in: night) - length(awake, in: night)) / 60).rounded())
    return minutes > 0 ? minutes : nil
  }

  private static func length(_ all: [DateInterval], in night: DateInterval) -> TimeInterval {
    var sum: TimeInterval = 0
    var end = night.start
    for part in all.compactMap({ $0.intersection(with: night) }).sorted() where part.end > end {
      sum += part.end.timeIntervalSince(max(part.start, end))
      end = part.end
    }
    return sum
  }
}

/// Apple Health, náprotivok Health.kt. Appka z neho len číta, len to, čo používateľ povolil, a len keď je otvorená.
///
/// Kroky a tep dáva spočítané samotný systém: ten vie, ktoré záznamy z hodiniek a z telefónu sa prekrývajú.
final class Health {
  private static let steps = HKQuantityType(.stepCount)
  private static let weight = HKQuantityType(.bodyMass)
  private static let heart = HKQuantityType(.heartRate)
  private static let resting = HKQuantityType(.restingHeartRate)
  private static let sleep = HKCategoryType(.sleepAnalysis)
  private static let all: Set<HKObjectType> = [steps, weight, heart, resting, sleep]
  private static let bpm = HKUnit.count().unitDivided(by: .minute())

  private let store = HKHealthStore()

  func call(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) -> Bool {
    switch call.method {
    case "healthState":
      answer(result) { try await self.state() }
    case "healthAsk":
      answer(result) {
        try await self.store.requestAuthorization(toShare: [], read: Self.all)
        return try await self.state()
      }
    case "healthRead":
      let a = call.arguments as! [String: String]
      answer(result) { try await self.read(a["from"]!, a["to"]!) }
    case "healthSettings":
      UIApplication.shared.open(URL(string: "x-apple-health://")!)
      result(nil)
    default:
      return false
    }
    return true
  }

  private func answer(_ result: @escaping FlutterResult, _ work: @escaping () async throws -> Any) {
    Task { @MainActor in
      do { result(try await work()) } catch { result(Calls.error("health", error)) }
    }
  }

  /// Systém neprezradí, čo používateľ povolil, len či sa ho už appka opýtala. Potom je tu uvedené všetko.
  private func state() async throws -> [String: Any] {
    guard HKHealthStore.isHealthDataAvailable() else { return ["state": "missing", "granted": [String]()] }
    let asked = try await store.statusForAuthorizationRequest(toShare: [], read: Self.all) == .unnecessary
    return ["state": "ready", "granted": asked ? ["steps", "weight", "heart", "sleep"] : []]
  }

  func read(_ from: String, _ to: String) async throws -> [String: Any] {
    var days: [String: [String: Any]] = [:]
    func put(_ day: String, _ name: String, _ value: HKQuantity?, _ unit: HKUnit) {
      if let value { days[day, default: [:]][name] = Int(value.doubleValue(for: unit).rounded()) }
    }
    for (day, s) in try await daily(Self.steps, .cumulativeSum, from, to) {
      put(day, "steps", s.sumQuantity(), .count())
    }
    for (day, s) in try await daily(Self.resting, .discreteAverage, from, to) {
      put(day, "restingBpm", s.averageQuantity(), Self.bpm)
    }
    for (day, s) in try await daily(Self.heart, [.discreteAverage, .discreteMin, .discreteMax], from, to) {
      put(day, "meanBpm", s.averageQuantity(), Self.bpm)
      put(day, "minBpm", s.minimumQuantity(), Self.bpm)
      put(day, "maxBpm", s.maximumQuantity(), Self.bpm)
    }
    for (day, minutes) in try await nights(from, to) { days[day, default: [:]]["sleepMin"] = minutes }
    return [
      "days": days.sorted { $0.key < $1.key }.map { day, values in values.merging(["day": day]) { a, _ in a } },
      "weights": try await weights(from, to),
    ]
  }

  private func daily(_ type: HKQuantityType, _ options: HKStatisticsOptions, _ from: String, _ to: String)
    async throws -> [(String, HKStatistics)]
  {
    let days = ShiftedDay.active.days(from, to)
    let start = days.first!.time.start
    let all: [HKStatistics] = try await withCheckedThrowingContinuation { done in
      let query = HKStatisticsCollectionQuery(
        quantityType: type, quantitySamplePredicate: HKQuery.predicateForSamples(withStart: start, end: days.last!.time.end),
        options: options, anchorDate: start, intervalComponents: DateComponents(day: 1))
      query.initialResultsHandler = { _, found, error in
        if let error { done.resume(throwing: error) } else { done.resume(returning: found?.statistics() ?? []) }
      }
      store.execute(query)
    }
    // Podľa stredu dňa, aby ho zmena času neposunula k susednému.
    return all.compactMap { s in
      let middle = s.startDate.addingTimeInterval(12 * 3600)
      return days.first { $0.time.contains(middle) }.map { ($0.day, s) }
    }
  }

  private func nights(_ from: String, _ to: String) async throws -> [(String, Int)] {
    let nights = ShiftedDay.night.days(from, to)
    let found = try await samples(Self.sleep, nights.first!.time.start, nights.last!.time.end).map { $0 as! HKCategorySample }
    func times(_ take: (HKCategoryValueSleepAnalysis?) -> Bool) -> [DateInterval] {
      found.filter { take(HKCategoryValueSleepAnalysis(rawValue: $0.value)) }
        .map { DateInterval(start: $0.startDate, end: $0.endDate) }
    }
    let awake = times { $0 == .awake }
    let asleep = times { $0 != .awake && $0 != .inBed }
    return nights.compactMap { night in
      Sleep.minutes(asleep: asleep, awake: awake, in: night.time).map { (night.day, $0) }
    }
  }

  private func weights(_ from: String, _ to: String) async throws -> [[String: Any]] {
    let days = ShiftedDay.active.days(from, to)
    return try await samples(Self.weight, days.first!.time.start, days.last!.time.end).map { sample in
      let zone = (sample.metadata?[HKMetadataKeyTimeZone] as? String).flatMap(TimeZone.init(identifier:)) ?? .current
      return [
        "at": Int(sample.startDate.timeIntervalSince1970 * 1000),
        "offsetMin": zone.secondsFromGMT(for: sample.startDate) / 60,
        "kg": (sample as! HKQuantitySample).quantity.doubleValue(for: .gramUnit(with: .kilo)),
      ]
    }
  }

  private func samples(_ type: HKSampleType, _ start: Date, _ end: Date) async throws -> [HKSample] {
    try await withCheckedThrowingContinuation { done in
      store.execute(
        HKSampleQuery(
          sampleType: type, predicate: HKQuery.predicateForSamples(withStart: start, end: end),
          limit: HKObjectQueryNoLimit, sortDescriptors: nil
        ) { _, found, error in
          if let error { done.resume(throwing: error) } else { done.resume(returning: found ?? []) }
        })
    }
  }
}
