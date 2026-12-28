import Foundation
import UserNotifications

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
}

/// Čo telefón vie o dnešku bez otvorenej appky. Posiela to Dart po každej zmene.
struct Today: Codable, Equatable {
  var day = ""
  var kcal = 0
  var goal = 0
  var weighed = false
  var closed = false

  private static let key = "today"

  static func load() -> Today {
    guard let data = UserDefaults.standard.data(forKey: key) else { return Today() }
    return (try? JSONDecoder().decode(Today.self, from: data)) ?? Today()
  }

  func save() { UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.key) }
}

/// Najviac dve pripomienky denne.
///
/// iOS nedovolí appke tesne pred zobrazením overiť, či je pripomienka splnená. Naplánujú sa preto
/// jednotlivé dni dopredu a po každej zmene dneška sa plán prerobí.
enum Reminders {
  enum What: String, CaseIterable { case weigh, close }

  /// Systém drží najviac 64 naplánovaných upozornení, dve pripomienky sa musia zmestiť.
  private static let days = 30

  static func plan(minutes: Int?, doneDay: String?, now: Date, calendar: Calendar = .current) -> [Date] {
    guard let minutes else { return [] }
    let midnight = calendar.startOfDay(for: now)
    return (0...days).compactMap { offset in
      let day = calendar.date(byAdding: .day, value: offset, to: midnight)!
      return calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day)
    }
    .filter { $0 > now && DayKey.of($0, calendar) != doneDay }
    .prefix(days).map { $0 }
  }

  static func set(weigh: Int?, close: Int?) {
    let defaults = UserDefaults.standard
    defaults.set(weigh, forKey: "remind.weigh")
    defaults.set(close, forKey: "remind.close")
    refresh()
  }

  /// Prerobí plán a skryje splnené.
  static func refresh(now: Date = Date()) {
    let center = UNUserNotificationCenter.current()
    let today = Today.load()
    for what in What.allCases {
      let done = what == .weigh ? today.weighed : today.closed
      let minutes = UserDefaults.standard.object(forKey: "remind.\(what.rawValue)") as? Int
      let dates = plan(minutes: minutes, doneDay: done ? today.day : nil, now: now)
      let wanted = Dictionary(uniqueKeysWithValues: dates.map { (id(what, $0), $0) })
      let content = UNMutableNotificationContent()
      content.title = Language.text("remind_\(what.rawValue)")
      content.body = Language.text("remind_\(what.rawValue)_text")
      content.sound = .default
      center.getPendingNotificationRequests { pending in
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(what.rawValue) }
        center.removePendingNotificationRequests(withIdentifiers: ours.filter { wanted[$0] == nil })
        for (id, date) in wanted {
          let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
          let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
          // Rovnaké meno nahradí staré upozornenie, zmení sa tak aj jazyk.
          center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
      }
      if done {
        center.getDeliveredNotifications { shown in
          let ours = shown.map(\.request.identifier).filter { $0.hasPrefix(what.rawValue) }
          center.removeDeliveredNotifications(withIdentifiers: ours)
        }
      }
    }
  }

  private static func id(_ what: What, _ date: Date) -> String {
    "\(what.rawValue) \(Int(date.timeIntervalSince1970))"
  }
}

/// Ťuknutie na widget alebo pripomienku, ktorým sa appka otvorila. Platí raz.
enum Launch {
  private(set) static var by: String?

  static func opened(by what: String?) { by = what }

  static func take() -> String? {
    defer { by = nil }
    return by
  }
}
