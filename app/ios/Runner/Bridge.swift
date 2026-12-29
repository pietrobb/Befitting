import Flutter
import UIKit
import WidgetKit

/// Rozhranie `befitting/tracking` z `lib/tracking.dart`, náprotivok MainActivity.kt.
final class Bridge {
  private let permissions = Permissions()
  private let pickers = Pickers()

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
    case "askNotifications":
      permissions.askNotifications()
      result(nil)
    case "setEnabled":
      Tracker.shared.setEnabled(call.arguments as! Bool)
      result(nil)
    case "goOut":
      Tracker.shared.goOut(Sport.of(call.arguments as? String)) { result($0) }
    case "stop":
      Tracker.shared.stop()
      result(nil)
    case "decide":
      let a = call.arguments as! [String: Any]
      Tracker.shared.store.decide(a["id"] as! String, keep: a["keep"] as! Bool)
      result(nil)
    case "delete":
      Tracker.shared.store.delete(call.arguments as! String)
      result(nil)
    case "forgetSteps":
      Tracker.shared.forgetSteps()
      Diag.forget()
      Exports.forget()
      result(nil)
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
      result(nil)
    case "reminders":
      let a = call.arguments as! [String: Any]
      Reminders.set([.weigh: a["weigh"] as? Int, .close: a["close"] as? Int, .confirm: a["confirm"] as? Int])
      result(nil)
    case "launchedBy":
      result(Launch.take())
    case "dictate":
      Dictation.open(language: Language.code) { r in
        switch r {
        case .success(let said): result(said)
        case .failure(let e): result(Self.error("missing", e))
        }
      }
    case "comeBack":
      Pickers.closeBrowser()
      result(nil)
    case "exportDir":
      result(Exports.fresh().path)
    case "sendFile":
      Pickers.send(URL(fileURLWithPath: call.arguments as! String))
      result(nil)
    case "share":
      background(result, "file") {
        let all = try? FileManager.default.contentsOfDirectory(at: Tracking.tracks, includingPropertiesForKeys: nil)
        let tracks = (all ?? []).filter { $0.pathExtension == "track" }
        return try Exports.zip(tracks + [Diag.file], name: "befitting-trasy")
      } then: { (zip: URL) in
        Pickers.send(zip)
        return nil
      }
    case "saveFile":
      let path = call.arguments as! String
      pickers.save(URL(fileURLWithPath: path)) { result($0 == nil ? nil : path) }
    case "openFile":
      pickers.open { [unowned self] url in
        guard let url else { return result(nil) }
        background(result, "file") {
          let copy = Exports.fresh().appendingPathComponent("obnova.zip")
          try FileManager.default.moveItem(at: url, to: copy)
          return copy
        } then: { (copy: URL) in copy.path }
      }
    case "pickFolder":
      pickers.folder { url in
        guard let url else { return result(nil) }
        do {
          let folder = try BackupFolder(keeping: url)
          result(["uri": folder.uri, "name": folder.name])
        } catch { result(Self.error("folder", error)) }
      }
    case "saveToFolder":
      let a = call.arguments as! [String: String]
      background(result, "folder") {
        try BackupFolder(uri: a["folder"]!).save(URL(fileURLWithPath: a["path"]!))
      } then: { nil }
    case "saveToGallery":
      Pickers.saveToLibrary(URL(fileURLWithPath: call.arguments as! String)) { e in
        DispatchQueue.main.async { result(e.map { Self.error("gallery", $0) }) }
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  /// Prácu so súbormi, ktoré môžu byť aj v pomalom cloude, spraví mimo hlavného vlákna.
  private func background<T>(
    _ result: @escaping FlutterResult, _ code: String, _ work: @escaping () throws -> T,
    then: @escaping (T) -> Any?
  ) {
    DispatchQueue.global(qos: .userInitiated).async {
      let done = Result { try work() }
      DispatchQueue.main.async {
        switch done {
        case .success(let value): result(then(value))
        case .failure(let e): result(Self.error(code, e))
        }
      }
    }
  }

  private static func error(_ code: String, _ e: Error) -> FlutterError {
    FlutterError(code: code, message: e.localizedDescription, details: nil)
  }
}
