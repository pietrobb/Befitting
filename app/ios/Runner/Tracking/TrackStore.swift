import Foundation

/// Trasy v textových súboroch `<uuid>.track`. Formát opisuje TrackStore.kt a musí byť zhodný,
/// inak by sa záloha medzi Androidom a iPhone nepreniesla.
///
/// Do súboru sa len pripisuje, takže pád poškodí nanajvýš posledný riadok.
final class TrackStore {
  static let tail = 4096
  private static let syncMs: Int64 = 15_000
  private static let routeLines: Set<Substring> = ["P;", "N;", "B;"]

  private let dir: URL
  private let fm = FileManager.default
  private var file: URL?
  private var out: FileHandle?
  private var buffer = ""
  private var lastSyncMs: Int64 = 0

  init(_ dir: URL) { self.dir = dir }

  func apply(_ e: Effect) {
    if case .trackBegin(let startMs, let manual, let sport) = e {
      try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
      open(dir.appendingPathComponent("\(UUID().uuidString.lowercased()).track"))
      let start = Date(timeIntervalSince1970: Double(startMs) / 1000)
      buffer += "V;1\nS;\(startMs);\(manual ? 1 : 0);\(TimeZone.current.secondsFromGMT(for: start) / 60)\n"
      if !sport.bySteps { buffer += "A;\(sport.rawValue)\n" }
      flush()
      lastSyncMs = startMs
      return
    }
    guard out != nil else { return }
    let t: Int64
    switch e {
    case .trackPoint(let f):
      let height = f.altitudeM.map { Self.number($0, 2) } ?? ""
      let speed = f.speedMps.map { Self.number($0, 3) } ?? ""
      buffer += "P;\(Self.place(f));\(height);\(speed)\n"
      t = f.timeMs
    case .trackRough(let f):
      buffer += "N;\(Self.place(f))\n"
      t = f.timeMs
    case .trackPressure(let time, let hPa):
      buffer += "B;\(time);\(Self.number(hPa, 4))\n"
      t = time
    case .trackSteps(let time, let count):
      buffer += "K;\(time);\(count)\n"
      t = time
    case .stateChanged(let time, let state, let reason):
      buffer += "M;\(time);\(state.rawValue);\(reason)\n"
      flush()
      t = time
    case .trackEnd(let endMs, let kind, let reason):
      return end("E;\(endMs);\(kind.rawValue);\(reason)", kind)
    case .trackBegin:
      return
    }
    if t - lastSyncMs >= Self.syncMs {
      flush()
      lastSyncMs = t
    }
  }

  func flush() {
    guard let out, !buffer.isEmpty else { return }
    do {
      try out.write(contentsOf: Data(buffer.utf8))
      try out.synchronize()
      buffer = ""
    } catch {
      Diag.log("track_write", "\(error)")  // Plný disk nesmie zhodiť záznam.
    }
  }

  /// Nájde neuzavretú trasu a otvorí ju na pokračovanie. Hľadá mimo hlavného vlákna, výsledok doručí naň.
  /// Kým nepríde, nesmie sa začať nová trasa.
  func resume(_ done: @escaping (Snapshot?) -> Void) {
    DispatchQueue.global(qos: .userInitiated).async { [self] in
      let found = findOpen()
      DispatchQueue.main.async { [self] in
        if let found {
          open(found.file)
          buffer = "\n"  // Oddelí prípadný useknutý riadok.
          flush()
        }
        done(found?.snapshot)
      }
    }
  }

  private func findOpen() -> (file: URL, snapshot: Snapshot)? {
    let changed = { (f: URL) in
      (try? f.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
    }
    guard let f = unfinished().max(by: { changed($0) < changed($1) }) else { return nil }
    guard let s = snapshot(lines(f)) else {
      try? fm.removeItem(at: f)  // Bez hlavičky niet čo obnoviť.
      return nil
    }
    return (f, s)
  }

  func decide(_ id: String, keep: Bool) {
    guard let f = byId(id), let last = lines(f).last(where: { $0.hasPrefix("E;") }) else { return }
    let p = last.components(separatedBy: ";")
    guard p.count == 4 else { return }
    let kind = keep ? TrackKind.walk : .indoor
    rewrite(f, keepRoute: keep, endLine: "E;\(p[1]);\(kind.rawValue);\(p[3])")
  }

  func delete(_ id: String) {
    if let f = byId(id), f != file { try? fm.removeItem(at: f) }
  }

  private func byId(_ id: String) -> URL? {
    guard let uuid = UUID(uuidString: id) else { return nil }
    let f = dir.appendingPathComponent("\(uuid.uuidString.lowercased()).track")
    return fm.fileExists(atPath: f.path) ? f : nil
  }

  private func unfinished() -> [URL] {
    ((try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? [])
      .filter { $0.pathExtension == "track" && !ended($0) }
  }

  /// Za koncom záznamu môže byť už len orezanie a rozdelenie, preto stačí koniec súboru.
  /// Súbor, ktorý sa nedá prečítať, sa necháva na pokoji: po reštarte telefónu sú do prvého odomknutia zašifrované.
  private func ended(_ f: URL) -> Bool {
    guard let h = try? FileHandle(forReadingFrom: f) else { return true }
    defer { try? h.close() }
    guard let size = try? h.seekToEnd() else { return true }
    let from = size > UInt64(Self.tail) ? size - UInt64(Self.tail) : 0
    guard (try? h.seek(toOffset: from)) != nil else { return true }
    guard let data = try? h.readToEnd() else { return size > 0 }  // Prázdny súbor nevráti nič.
    // Prvý riadok je useknutý, ak sa nečíta od začiatku súboru.
    return String(decoding: data, as: UTF8.self).split(separator: "\n", omittingEmptySubsequences: false)
      .dropFirst(from > 0 ? 1 : 0).contains { $0.hasPrefix("E;") }
  }

  private func lines(_ f: URL) -> [String] {
    guard let data = try? Data(contentsOf: f) else { return [] }
    return String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init)
  }

  private func open(_ f: URL) {
    try? out?.close()
    if !fm.fileExists(atPath: f.path) { fm.createFile(atPath: f.path, contents: nil) }
    file = f
    out = try? FileHandle(forWritingTo: f)
    _ = try? out?.seekToEnd()
    buffer = ""
  }

  private func end(_ line: String, _ kind: TrackKind) {
    buffer += line + "\n"
    flush()
    try? out?.close()
    out = nil
    let f = file
    file = nil
    if let f, kind == .indoor || kind == .unplaced { rewrite(f, keepRoute: false, endLine: line) }
  }

  /// Prepíše súbor naraz, aby pád uprostred nezničil pôvodný.
  private func rewrite(_ f: URL, keepRoute: Bool, endLine: String) {
    let kept = lines(f).filter { !$0.hasPrefix("E;") && (keepRoute || !Self.routeLines.contains($0.prefix(2))) }
    try? Data(((kept + [endLine]).joined(separator: "\n") + "\n").utf8).write(to: f, options: .atomic)
  }

  private func snapshot(_ lines: [String]) -> Snapshot? {
    var startMs: Int64?
    var manual = false
    var lastMotion: Int64 = 0
    var sport = Sport.walk
    var anchor: Fix?
    let home = HomeRadius()
    for line in lines {
      let p = line.components(separatedBy: ";")
      switch p[0] {
      case "S" where p.count >= 3:
        guard let t = Int64(p[1]) else { continue }
        startMs = t
        manual = p[2] == "1"
        lastMotion = t
      case "A" where p.count == 2:
        sport = Sport.of(p[1])
      case "K" where p.count == 3:
        if let t = Int64(p[1]) { lastMotion = t }
      case "P" where p.count == 7:
        guard let fix = Self.fix(p) else { continue }
        home.add(fix)
        if sport.bySteps || fix.accuracyM > MotionMachine.maxAccuracyM { continue }
        let from = anchor ?? fix
        anchor = from
        if from.distance(to: fix) >= MotionMachine.minRollM {
          anchor = fix
          lastMotion = fix.timeMs
        }
      case "N" where p.count == 5:
        if let fix = Self.fix(p) { home.addRough(fix) }
      default:
        continue
      }
    }
    return startMs.map { Snapshot(startMs: $0, manual: manual, home: home, lastMotionMs: lastMotion, sport: sport) }
  }

  private static func fix(_ p: [String]) -> Fix? {
    guard let t = Int64(p[1]), let lat = Double(p[2]), let lon = Double(p[3]), let acc = Double(p[4]) else { return nil }
    return Fix(timeMs: t, lat: lat, lon: lon, accuracyM: acc, altitudeM: nil, speedMps: nil)
  }

  private static func place(_ f: Fix) -> String {
    "\(f.timeMs);\(number(f.lat, 7));\(number(f.lon, 7));\(number(f.accuracyM, 1))"
  }

  /// Sedem miest pri polohe je centimeter, ďalšie sú len šum.
  private static func number(_ v: Double, _ digits: Int) -> String {
    let p = pow(10, Double(digits))
    return "\((v * p).rounded() / p)"
  }
}
