import CoreLocation
import CoreMotion
import UIKit
import UserNotifications

/// Priečinky a stav sledovania pre obrazovky.
enum Tracking {
  /// Všetky dáta appky, náprotivok `filesDir` v Androide. Trasy sa nesmú samy dostať do zálohy na iCloude.
  static let files: URL = {
    let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    var dir = support.appendingPathComponent("files", isDirectory: true)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try? dir.setResourceValues(values)
    return dir
  }()

  static var tracks: URL { files.appendingPathComponent("tracks", isDirectory: true) }

  /// Kľúče číta TrackingStatus v `lib/tracking.dart`.
  static func status(_ permissions: Permissions, done: @escaping ([String: Any]) -> Void) {
    let tracker = Tracker.shared
    tracker.refreshSteps { answer(permissions, tracker, done) }
  }

  private static func answer(
    _ permissions: Permissions, _ tracker: Tracker, _ done: @escaping ([String: Any]) -> Void
  ) {
    var out: [String: Any] = [
      "flavor": "iphone",
      "enabled": tracker.enabled,
      // Žiadna služba tu nebeží, appku budí systém. Čo mu v tom bráni, hlásia povolenia a chyba nižšie.
      "serviceRunning": true,
      "state": tracker.state.rawValue,
      "location": permissions.location,
      "background": permissions.background,
      "activity": permissions.activity,
      // Výnimka zo šetrenia batérie na iPhone neexistuje, nie je čo opravovať.
      "battery": true,
      "barometer": CMAltimeter.isRelativeAltitudeAvailable(),
      "stepCounter": CMPedometer.isStepCountingAvailable(),
      "today": DayKey.of(Date()),
      "stepDays": tracker.steps.days,
      "phone": "Apple \(model), iOS \(UIDevice.current.systemVersion)",
      "tracksDir": tracks.path,
    ]
    if let error = tracker.blocked { out["error"] = error }
    UNUserNotificationCenter.current().getNotificationSettings { s in
      out["notifications"] = [.authorized, .provisional].contains(s.authorizationStatus)
      // Mimo hlavného vlákna: Apple varuje, že môže chvíľu trvať.
      out["gpsOn"] = CLLocationManager.locationServicesEnabled()
      DispatchQueue.main.async { done(out) }
    }
  }

  private static var model: String {
    if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
      return "\(simulated) (simulátor)"
    }
    var info = utsname()
    uname(&info)
    return withUnsafeBytes(of: &info.machine) { String(cString: $0.bindMemory(to: CChar.self).baseAddress!) }
  }
}
