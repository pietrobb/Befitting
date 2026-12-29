import Foundation
import UserNotifications

/// Najviac dve pripomienky denne.
///
/// iOS nedovolí appke tesne pred zobrazením overiť, či je pripomienka splnená. Naplánujú sa preto
/// jednotlivé dni dopredu a po každej zmene dneška sa plán prerobí.
enum Reminders {
  enum What: String, CaseIterable { case weigh, close, confirm }

  /// Systém drží najviac 64 naplánovaných upozornení, dve pripomienky denne sa musia zmestiť.
  private static let days = 30

  /// Čo ukázať v čase pripomienky [alarm], `nil` = nič. Večer príde najviac jedna: s nepotvrdeným jedlom
  /// sa deň uzavrieť nedá, preto má pri uzavretí prednosť a vlastný čas vtedy neplatí.
  static func shown(at alarm: What, on: (What) -> Bool, done: (What) -> Bool) -> What? {
    if alarm == .confirm && on(.close) { return nil }
    if alarm == .close && on(.confirm) && !done(.confirm) { return .confirm }
    return done(alarm) ? nil : alarm
  }

  /// Kedy ktorá pripomienka príde. [times] sú minúty od polnoci, vypnutá v nich nie je.
  static func plan(
    _ times: [What: Int], _ today: Today, now: Date, calendar: Calendar = .current
  ) -> [What: [Date]] {
    let midnight = calendar.startOfDay(for: now)
    var plan: [What: [Date]] = [:]
    for (alarm, minutes) in times {
      let next = (0...days).compactMap { offset -> (what: What, date: Date)? in
        let day = calendar.date(byAdding: .day, value: offset, to: midnight)!
        guard
          let date = calendar.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day), date > now,
          let what = shown(
            at: alarm, on: { times[$0] != nil }, done: { today.done($0, on: DayKey.of(date, calendar)) })
        else { return nil }
        return (what, date)
      }
      for (what, date) in next.prefix(days) { plan[what, default: []].append(date) }
    }
    return plan
  }

  static func set(_ times: [What: Int?]) {
    for (what, minutes) in times { UserDefaults.standard.set(minutes, forKey: key(what)) }
    refresh()
  }

  private static func key(_ what: What) -> String { "remind.\(what.rawValue)" }

  /// Čo je už naplánované. Dart hlási dnešok po každej zmene, plán sa pritom mení málokedy.
  private static var planned: [What: [String]] = [:]

  /// Prerobí plán a skryje splnené.
  static func refresh(now: Date = Date()) {
    let center = UNUserNotificationCenter.current()
    let today = Today.load()
    var times: [What: Int] = [:]
    for what in What.allCases { times[what] = UserDefaults.standard.object(forKey: key(what)) as? Int }
    let all = plan(times, today, now: now)
    for what in What.allCases {
      let done = today.done(what, on: DayKey.of(now))
      let dates = all[what] ?? []
      let texts = [Language.text("remind_\(what.rawValue)"), Language.text("remind_\(what.rawValue)_text")]
      let plan = texts + dates.map { id(what, $0) } + [done ? "done" : ""]
      if planned[what] == plan { continue }
      planned[what] = plan
      let wanted = Dictionary(uniqueKeysWithValues: dates.map { (id(what, $0), $0) })
      let content = UNMutableNotificationContent()
      content.title = texts[0]
      content.body = texts[1]
      content.sound = .default
      center.getPendingNotificationRequests { pending in
        let ours = pending.map(\.identifier).filter { $0.hasPrefix(what.rawValue) }
        center.removePendingNotificationRequests(withIdentifiers: ours.filter { wanted[$0] == nil })
        for (id, date) in wanted {
          let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
          let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
          // Rovnaké meno nahradí staré upozornenie, zmení sa tak aj jazyk.
          center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger)) { error in
            // Bez povolenia systém plán odmietne. Po udelení sa skúsi znova.
            if error != nil { DispatchQueue.main.async { planned[what] = nil } }
          }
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

extension Today {
  /// Či už pripomienka v deň [day] netreba. Nepotvrdené jedlo čaká aj na ďalší deň, ostatné platí len pre svoj.
  func done(_ what: Reminders.What, on day: String) -> Bool {
    switch what {
    case .weigh: return weighed && day == self.day
    case .close: return closed && day == self.day
    case .confirm: return unconfirmed == 0
    }
  }
}

/// Ťuknutie na widget alebo pripomienku, ktorým sa appka otvorila. Platí raz.
enum Launch {
  /// Mená pozná `_openFromWidget` v `lib/home_page.dart`.
  private static var by: String?

  static func opened(by what: String) { by = what }

  /// Čo znamená odkaz widgetu, `nil` = nepatrí mu.
  static func what(_ url: URL) -> String? {
    guard url.scheme == "befitting", let host = url.host else { return nil }
    if host == "favorite" { return url.pathComponents.count == 2 ? "favorite:\(url.lastPathComponent)" : nil }
    return ["meal", "goOut", "food"].contains(host) ? host : nil
  }

  /// Kam vedie ťuknutie na pripomienku s menom [id].
  static func what(reminder id: String) -> String? {
    // Uzavretie dňa je na obrazovke Jedlo, na váhu sa appka po otvorení opýta sama.
    if id.hasPrefix(Reminders.What.close.rawValue) { return "food" }
    return id.hasPrefix(Reminders.What.confirm.rawValue) ? "confirm" : nil
  }

  static func take() -> String? {
    defer { by = nil }
    return by
  }
}
