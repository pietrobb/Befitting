import Flutter
import WidgetKit

/// Volania z Dartu, ktoré nepotrebujú obrazovku, náprotivok Calls.kt.
enum Calls {
  /// `false` = medzi ne nepatrí.
  static func withoutScreen(
    _ call: FlutterMethodCall, _ permissions: Permissions, _ result: @escaping FlutterResult
  ) -> Bool {
    switch call.method {
    case "status":
      Tracking.status(permissions) { result($0) }
    case "language":
      Language.save(call.arguments as! String)
      Reminders.refresh()
      WidgetCenter.shared.reloadAllTimelines()
      result(nil)
    case "today":
      let a = call.arguments as! [String: Any]
      let today = Today(
        day: a["day"] as! String, kcal: a["kcal"] as! Int, goal: a["goal"] as? Int ?? 0,
        weighed: a["weighed"] as! Bool, closed: a["closed"] as! Bool, unconfirmed: a["unconfirmed"] as! Int,
        favorites: (a["favorites"] as! [[String: String]]).map { .init(id: $0["id"]!, name: $0["name"]!) })
      if today != Today.load() {
        today.save()
        Reminders.refresh()
        WidgetCenter.shared.reloadAllTimelines()
      }
      Background.plan(
        waiting: a["waiting"] as! Int,
        backupAt: (a["backupAt"] as? Double).map { Date(timeIntervalSince1970: $0 / 1000) })
      result(nil)
    case "reminders":
      let a = call.arguments as! [String: Any]
      Reminders.set([.weigh: a["weigh"] as? Int, .close: a["close"] as? Int, .confirm: a["confirm"] as? Int])
      result(nil)
    case "saveToFolder":
      let a = call.arguments as! [String: String]
      background(result, "folder") {
        try BackupFolder(uri: a["folder"]!).save(URL(fileURLWithPath: a["path"]!))
      } then: { nil }
    default:
      return false
    }
    return true
  }

  /// Prácu so súbormi, ktoré môžu byť aj v pomalom cloude, spraví mimo hlavného vlákna.
  static func background<T>(
    _ result: @escaping FlutterResult, _ code: String, _ work: @escaping () throws -> T,
    then: @escaping (T) -> Any?
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      let done = Result { try work() }
      DispatchQueue.main.async {
        switch done {
        case .success(let value): result(then(value))
        case .failure(let e): result(error(code, e))
        }
      }
    }
  }

  static func error(_ code: String, _ e: Error) -> FlutterError {
    FlutterError(code: code, message: e.localizedDescription, details: nil)
  }
}
