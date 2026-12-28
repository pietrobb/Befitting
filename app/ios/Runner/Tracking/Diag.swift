import UIKit

/// Denník udalostí pre terénne testy (T9, T14), bez polohy. Riadok ako v Diag.kt:
/// čas UTC ms;udalosť;podrobnosti;batéria %;zostatok batérie µAh;nabíja sa 0/1
///
/// Zostatok v µAh iPhone appkám neposkytuje, pole zostáva prázdne.
enum Diag {
  private static let maxBytes = 2_000_000

  static var file: URL { Tracking.files.appendingPathComponent("diag.csv") }
  private static var old: URL { Tracking.files.appendingPathComponent("diag-old.csv") }

  static func log(_ event: String, _ detail: String = "") {
    let device = UIDevice.current
    device.isBatteryMonitoringEnabled = true
    let percent = device.batteryLevel < 0 ? "" : "\(Int((device.batteryLevel * 100).rounded()))"
    let charging = [.charging, .full].contains(device.batteryState) ? 1 : 0
    let clean = detail.replacingOccurrences(of: ";", with: ",").replacingOccurrences(of: "\n", with: " ")
    let line = "\(Int64(Date().timeIntervalSince1970 * 1000));\(event);\(clean);\(percent);;\(charging)\n"
    let fm = FileManager.default
    if let size = try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > maxBytes {
      try? fm.removeItem(at: old)
      try? fm.moveItem(at: file, to: old)
    }
    if !fm.fileExists(atPath: file.path) { fm.createFile(atPath: file.path, contents: nil) }
    guard let out = try? FileHandle(forWritingTo: file) else { return }
    defer { try? out.close() }
    _ = try? out.seekToEnd()
    try? out.write(contentsOf: Data(line.utf8))
  }

  static func forget() {
    try? FileManager.default.removeItem(at: file)
    try? FileManager.default.removeItem(at: old)
  }
}
