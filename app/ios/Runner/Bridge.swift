import Flutter
import UIKit

/// Rozhranie `befitting/tracking` z `lib/tracking.dart`, náprotivok MainActivity.kt.
final class Bridge {
  private let permissions = Permissions()
  private let pickers = Pickers()
  private let health = Health()

  init(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "befitting/tracking", binaryMessenger: messenger)
    channel.setMethodCallHandler { [unowned self] call, result in onCall(call, result) }
    Background.queue.screenOn(DartWorker(channel))
  }

  private func onCall(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    // Prvé volanie obrazovky. Práca bez nej musí najprv zavrieť dáta.
    case "status":
      Background.queue.whenFree { [self] in _ = Calls.withoutScreen(call, permissions, result) }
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
    case "launchedBy":
      result(Launch.take())
    case "dictate":
      Dictation.open(language: Language.code) { r in
        switch r {
        case .success(let said): result(said)
        case .failure(let e): result(Calls.error("missing", e))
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
      Calls.background(result, "file") {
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
        Calls.background(result, "file") {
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
        } catch { result(Calls.error("folder", error)) }
      }
    case "saveToGallery":
      Pickers.saveToLibrary(URL(fileURLWithPath: call.arguments as! String)) { e in
        DispatchQueue.main.async { result(e.map { Calls.error("gallery", $0) }) }
      }
    default:
      if !health.call(call, result), !Calls.withoutScreen(call, permissions, result) {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
