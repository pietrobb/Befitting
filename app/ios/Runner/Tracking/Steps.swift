import Foundation

/// Denný počet krokov (P10).
///
/// Android vedie súčet krokomera sám, iPhone si kroky pamätá 7 dní a na každý deň sa ho dá opýtať.
/// Nič sa preto nezdvojí ani nestratí, keď appka nebeží. Deň sa končí o 4:00 ako v jadre.
struct StepDays: Codable {
  private static let remembered = 7
  private static let key = "stepDays"

  private(set) var days: [String: Int] = [:]

  /// Odkedy sa kroky smú brať, po zmazaní dát sa staršie nesmú vrátiť.
  private var since: Date?

  struct Window { let day: String, from: Date, to: Date }

  func windows(now: Date, _ calendar: Calendar = .current) -> [Window] {
    let today = calendar.date(byAdding: .hour, value: -DayKey.endHour, to: now)!
    return (0..<Self.remembered).reversed().compactMap { back in
      let day = calendar.date(byAdding: .day, value: -back, to: today)!
      let start = calendar.date(bySettingHour: DayKey.endHour, minute: 0, second: 0, of: day)!
      let next = calendar.date(byAdding: .day, value: 1, to: start)!
      let from = max(start, since ?? start)
      let to = min(next, now)
      return from < to ? Window(day: DayKey.of(start, calendar), from: from, to: to) : nil
    }
  }

  /// Z najstaršieho dňa si systém postupne pamätá menej, raz zistené kroky sa preto neuberajú.
  mutating func record(_ day: String, _ steps: Int) {
    if steps > days[day] ?? 0 { days[day] = steps }
  }

  mutating func forget(now: Date = Date()) {
    days = [:]
    since = now
  }

  static func load() -> StepDays {
    guard let data = UserDefaults.standard.data(forKey: key) else { return StepDays() }
    return (try? JSONDecoder().decode(StepDays.self, from: data)) ?? StepDays()
  }

  func save() { UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.key) }
}

/// Kroky za posledné minúty, ktoré telefón napočítal, kým appka spala.
struct WalkHistory {
  static let minuteMs: Int64 = 60_000

  /// Toľko krokov za minútu je chôdza, aj pomalá.
  private static let walking = 40

  /// Zastavenie na prechode alebo pri susedovi.
  private static let maxGap = 2

  /// Dlhšia chôdza by appku zobudila už skôr.
  private static let searchedMinutes: Int64 = 40

  let startMs: Int64
  let perMinute: [Int]

  /// Odkiaľ hľadať chôdzu, ktorá ešte nie je v žiadnej trase.
  static func searchFrom(now: Int64, lastEndMs: Int64) -> Int64 {
    max(now - searchedMinutes * minuteMs, lastEndMs)
  }

  /// Kde sa začala chôdza, ktorá ešte trvá.
  var walkStartMs: Int64? {
    var first: Int?
    var gap = 0
    for i in perMinute.indices.reversed() {
      if perMinute[i] >= Self.walking {
        first = i
        gap = 0
      } else {
        gap += 1
        if gap > Self.maxGap { break }
      }
    }
    return first.map { startMs + Int64($0) * Self.minuteMs }
  }

  /// Rozloží minútové súčty po 5 sekundách, ako ich hlási krokomer naživo.
  func steps(from: Int64) -> [(timeMs: Int64, count: Int)] {
    let slots = 12
    return perMinute.enumerated().flatMap { minute, total -> [(timeMs: Int64, count: Int)] in
      let begin = startMs + Int64(minute) * Self.minuteMs
      guard begin >= from else { return [] }
      return (1...slots).compactMap { slot in
        let count = total * slot / slots - total * (slot - 1) / slots
        return count > 0 ? (begin + Int64(slot) * Self.minuteMs / Int64(slots), count) : nil
      }
    }
  }
}

extension MotionMachine {
  /// Appka sa zobudila uprostred chôdze: prejde kroky od jej začiatku, akoby bola celý čas hore.
  func replay(_ h: WalkHistory) -> [Effect] {
    guard state == .idle, let start = h.walkStartMs else { return [] }
    return onWalkingHint(start) + catchUp(h, from: start)
  }

  /// Obnoví záznam po páde a doplní, čo sa medzitým nachodilo.
  func restore(_ s: Snapshot, history h: WalkHistory, now: Int64) -> [Effect] {
    guard s.sport.bySteps else { return restore(s, now) }
    let resumed = restore(s, s.lastMotionMs) + catchUp(h, from: h.startMs)
    return resumed + (state == .idle ? [] : onTick(now))
  }

  func catchUp(_ h: WalkHistory, from: Int64) -> [Effect] {
    var out: [Effect] = []
    let known = h.steps(from: from)
    for (t, count) in known {
      // Dlhá prestávka medzi krokmi musí záznam pozastaviť alebo ukončiť skôr, než príde ďalší krok.
      out += onTick(t - 1)
      if state == .idle { break }
      out += onSteps(t, count)
    }
    return out
  }
}
