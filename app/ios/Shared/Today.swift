import Foundation

/// Úložisko spoločné pre appku a widget.
let shared = UserDefaults(suiteName: "group.io.github.pietrobb.befitting") ?? .standard

/// Deň appky ako RRRR-MM-DD, končí sa o 4:00 ako v jadre.
enum DayKey {
  static let endHour = 4

  static func of(_ date: Date, _ calendar: Calendar = .current) -> String {
    var day = date
    if calendar.component(.hour, from: date) < endHour {
      day = calendar.date(byAdding: .day, value: -1, to: date)!
    }
    var gregorian = Calendar(identifier: .gregorian)
    gregorian.timeZone = calendar.timeZone
    let c = gregorian.dateComponents([.year, .month, .day], from: day)
    return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
  }

  /// Kedy sa skončí deň, v ktorom je [date].
  static func end(after date: Date, _ calendar: Calendar = .current) -> Date {
    calendar.nextDate(after: date, matching: DateComponents(hour: endHour, minute: 0), matchingPolicy: .nextTime)!
  }
}

/// Čo telefón vie o dnešku bez otvorenej appky. Posiela to Dart po každej zmene.
struct Today: Codable, Equatable {
  private static let key = "today"

  var day = ""
  var kcal = 0
  var goal = 0
  var weighed = false
  var closed = false
  /// Koľko jedál čaká na potvrdenie, aj zo starších dní.
  var unconfirmed = 0
  var favorites: [Favorite] = []

  /// Obľúbené jedlo do widgetu.
  struct Favorite: Codable, Equatable {
    let id: String
    let name: String
  }

  /// Zjedené zo včerajška už neplatí, cieľ, nepotvrdené a obľúbené jedlá áno.
  func on(_ date: Date, _ calendar: Calendar = .current) -> Today {
    let now = DayKey.of(date, calendar)
    return day == now ? self : Today(day: now, goal: goal, unconfirmed: unconfirmed, favorites: favorites)
  }

  /// S pevnou medzerou medzi tisíckami.
  static func grouped(_ n: Int) -> String {
    let digits = Array(String(n))
    return digits.enumerated().map { i, d in
      (i > 0 && (digits.count - i) % 3 == 0 ? "\u{00A0}" : "") + String(d)
    }.joined()
  }

  static func load() -> Today {
    guard let data = shared.data(forKey: key) else { return Today() }
    return (try? JSONDecoder().decode(Today.self, from: data)) ?? Today()
  }

  func save() { shared.set(try? JSONEncoder().encode(self), forKey: Self.key) }
}
