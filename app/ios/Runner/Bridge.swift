import Flutter
import UIKit

/// Rozhranie `befitting/tracking` z `lib/tracking.dart`, náprotivok MainActivity.kt.
final class Bridge {
  private let permissions = Permissions()

  init(messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: "befitting/tracking", binaryMessenger: messenger)
      .setMethodCallHandler { [unowned self] call, result in onCall(call, result) }
  }

  private func onCall(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "status":
      Tracking.status(permissions) { result($0) }
    case "fix":
      permissions.fix(call.arguments as! String)
      result(nil)
    case "language":
      Language.save(call.arguments as! String)
      Reminders.refresh()
      result(nil)
    case "today":
      let a = call.arguments as! [String: Any]
      let today = Today(
        day: a["day"] as! String, kcal: a["kcal"] as! Int, goal: a["goal"] as? Int ?? 0,
        weighed: a["weighed"] as! Bool, closed: a["closed"] as! Bool)
      if today != Today.load() {
        today.save()
        Reminders.refresh()
      }
      result(nil)
    case "reminders":
      let a = call.arguments as! [String: Any]
      Reminders.set(weigh: a["weigh"] as? Int, close: a["close"] as? Int)
      result(nil)
    case "launchedBy":
      result(Launch.take())
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
