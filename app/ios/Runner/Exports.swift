import UIKit

/// Súbory, ktoré z appky odchádzajú alebo do nej prichádzajú.
enum Exports {
  private static let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]

  /// Prázdny priečinok na jeden export. Súkromné súbory v ňom nezostávajú dlhšie než do ďalšieho.
  static func fresh() -> URL {
    let dir = caches.appendingPathComponent("export", isDirectory: true)
    try? FileManager.default.removeItem(at: dir)
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    return dir
  }

  /// Zmaže všetky dočasné súbory: exporty, vybrané zálohy aj kópie fotiek z fotoaparátu.
  static func forget(in dirs: [URL] = [caches, FileManager.default.temporaryDirectory]) {
    let fm = FileManager.default
    // Pamäť grafiky patrí systému a bežiaca appka ju má otvorenú, údaje používateľa v nej nie sú.
    let system = Bundle.main.bundleIdentifier!
    for dir in dirs {
      for f in (try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
      where f.lastPathComponent != system && !f.lastPathComponent.hasPrefix("com.apple.") {
        try? fm.removeItem(at: f)
      }
    }
  }

  /// ZIP spraví sám systém: priečinok pripravený na odoslanie zabalí. Chýbajúce súbory vynechá.
  static func zip(_ files: [URL], name: String) throws -> URL {
    let fm = FileManager.default
    let out = fresh()
    let folder = out.appendingPathComponent(name, isDirectory: true)
    try fm.createDirectory(at: folder, withIntermediateDirectories: true)
    for f in files where fm.fileExists(atPath: f.path) {
      try fm.copyItem(at: f, to: folder.appendingPathComponent(f.lastPathComponent))
    }
    let zip = out.appendingPathComponent("\(name).zip")
    var failure: NSError?
    var copied: Result<Void, Error>?
    NSFileCoordinator().coordinate(readingItemAt: folder, options: .forUploading, error: &failure) { made in
      copied = Result { try fm.copyItem(at: made, to: zip) }
    }
    if let failure { throw failure }
    try copied?.get()
    try fm.removeItem(at: folder)
    return zip
  }
}

/// Priečinok na týždenné zálohy, ktorý vybral používateľ. Môže byť aj v iCloude alebo v inej appke.
struct BackupFolder {
  private static let keep = 4
  private static let ours = #"^befitting-tyzdenna-\d{4}-\d{2}-\d{2}.*\.zip$"#

  let url: URL

  /// Povolenie na priečinok uložené ako text, platí aj po reštarte telefónu.
  let uri: String

  init(keeping url: URL) throws {
    let open = url.startAccessingSecurityScopedResource()
    defer { if open { url.stopAccessingSecurityScopedResource() } }
    self.url = url
    uri = try url.bookmarkData().base64EncodedString()
  }

  init(uri: String) throws {
    guard let data = Data(base64Encoded: uri) else { throw CocoaError(.fileNoSuchFile) }
    var stale = false
    url = try URL(resolvingBookmarkData: data, bookmarkDataIsStale: &stale)
    self.uri = uri
  }

  var name: String {
    let found = try? url.resourceValues(forKeys: [.localizedNameKey]).localizedName
    // Tak sa volá samotné „Na mojom iPhone“, používateľ toto meno nikdy nevidel.
    return found == nil || found == "File Provider Storage" ? Language.text("folder_chosen") : found!
  }

  /// Uloží zálohu a až po úspechu zmaže staré, najnovšie zostanú. Cudzích súborov sa nedotkne.
  func save(_ file: URL) throws {
    let open = url.startAccessingSecurityScopedResource()
    defer { if open { url.stopAccessingSecurityScopedResource() } }
    let fm = FileManager.default
    let data = try Data(contentsOf: file, options: .mappedIfSafe)
    var failure: NSError?
    var written: Result<Void, Error>?
    let target = url.appendingPathComponent(file.lastPathComponent)
    NSFileCoordinator().coordinate(writingItemAt: target, options: .forReplacing, error: &failure) { to in
      written = Result { try data.write(to: to, options: .atomic) }
    }
    if let failure { throw failure }
    try written?.get()
    // Názov s dátumom sa dá zoradiť podľa abecedy.
    let ours = try fm.contentsOfDirectory(atPath: url.path)
      .filter { $0.range(of: Self.ours, options: .regularExpression) != nil }
    for old in ours.sorted(by: >).dropFirst(Self.keep) {
      try? fm.removeItem(at: url.appendingPathComponent(old))
    }
  }
}
