import XCTest

@testable import Runner

final class FilesTests: XCTestCase {
  private var dir: URL!
  private let fm = FileManager.default

  override func setUpWithError() throws {
    dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
  }

  override func tearDown() { try? fm.removeItem(at: dir) }

  private func backup(_ day: String, _ text: String = "obsah") throws -> URL {
    let from = Exports.fresh().appendingPathComponent("befitting-tyzdenna-\(day).zip")
    try Data(text.utf8).write(to: from)
    return from
  }

  private func names() throws -> [String] { try fm.contentsOfDirectory(atPath: dir.path).sorted() }

  func test_zostanu_styri_najnovsie_zalohy_a_cudzie_subory() throws {
    try Data().write(to: dir.appendingPathComponent("dovolenka.zip"))
    let folder = try BackupFolder(keeping: dir)
    for day in ["2026-11-30", "2026-12-07", "2026-12-14", "2026-12-21", "2026-12-28"] {
      try folder.save(try backup(day))
    }
    XCTAssertEqual(
      try names(),
      ["befitting-tyzdenna-2026-12-07.zip", "befitting-tyzdenna-2026-12-14.zip", "befitting-tyzdenna-2026-12-21.zip",
       "befitting-tyzdenna-2026-12-28.zip", "dovolenka.zip"])
  }

  func test_priecinok_sa_najde_aj_z_ulozeneho_textu() throws {
    let uri = try BackupFolder(keeping: dir).uri
    try BackupFolder(uri: uri).save(try backup("2026-12-28"))
    XCTAssertEqual(try names(), ["befitting-tyzdenna-2026-12-28.zip"])
  }

  func test_druha_zaloha_v_ten_isty_den_nahradi_prvu() throws {
    let folder = try BackupFolder(keeping: dir)
    try folder.save(try backup("2026-12-28", "prva"))
    try folder.save(try backup("2026-12-28", "druha"))
    let saved = try String(contentsOf: dir.appendingPathComponent("befitting-tyzdenna-2026-12-28.zip"), encoding: .utf8)
    XCTAssertEqual(saved, "druha")
  }

  func test_zmazany_priecinok_je_chyba() throws {
    let uri = try BackupFolder(keeping: dir).uri
    try fm.removeItem(at: dir)
    XCTAssertThrowsError(try BackupFolder(uri: uri).save(try backup("2026-12-28")))
  }

  func test_poskodeny_odkaz_je_chyba() {
    XCTAssertThrowsError(try BackupFolder(uri: "content://com.android/tree/x"))
  }

  func test_priecinok_na_export_je_vzdy_prazdny() throws {
    try Data().write(to: Exports.fresh().appendingPathComponent("stary.zip"))
    XCTAssertEqual(try fm.contentsOfDirectory(atPath: Exports.fresh().path), [])
  }

  func test_po_vymazani_nezostanu_docasne_subory_len_systemove() throws {
    let system = [Bundle.main.bundleIdentifier!, "com.apple.metal"]
    for name in system + ["export", "io.github.pietrobb.befitting-Inbox"] {
      let folder = dir.appendingPathComponent(name, isDirectory: true)
      try fm.createDirectory(at: folder, withIntermediateDirectories: true)
      try Data().write(to: folder.appendingPathComponent("subor"))
    }
    try Data().write(to: dir.appendingPathComponent("image_picker_1.jpg"))
    Exports.forget(in: [dir, dir.appendingPathComponent("chyba")])
    XCTAssertEqual(try names(), system.sorted())
  }

  func test_zabali_vybrane_subory() throws {
    let a = dir.appendingPathComponent("a.track")
    try Data("V;1".utf8).write(to: a)
    let zip = try Exports.zip([a, dir.appendingPathComponent("chyba.csv")], name: "befitting-trasy")
    XCTAssertEqual(zip.lastPathComponent, "befitting-trasy.zip")
    XCTAssertEqual(try Data(contentsOf: zip).prefix(2), Data("PK".utf8))
  }
}
