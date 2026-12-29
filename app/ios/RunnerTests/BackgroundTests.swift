import XCTest

@testable import Runner

final class BackgroundTests: XCTestCase {
  private let at = Date(timeIntervalSince1970: 1_800_000_000)
  private let fm = FileManager.default

  func test_bez_cakajucich_jedal_a_zalohy_sa_nic_neplanuje() {
    XCTAssertEqual(Background.due(waiting: 0, backupAt: nil, paused: [.meals: at, .backup: at]), [:])
  }

  func test_neuspech_sa_neskusa_hned_a_buduca_zaloha_caka_na_svoj_cas() {
    XCTAssertEqual(
      Background.due(waiting: 2, backupAt: at, paused: [.meals: at + 900, .backup: at + 3600]),
      [.meals: at + 900, .backup: at + 3600])
    XCTAssertEqual(Background.due(waiting: 0, backupAt: at + 7200, paused: [.backup: at + 3600]), [.backup: at + 7200])
    XCTAssertEqual(Background.due(waiting: 1, backupAt: nil, paused: [:]).keys.map(\.rawValue), ["meals"])
  }

  /// Bez mena v Info.plist by systém prácu odmietol naplánovať.
  func test_mena_prac_su_v_info_plist() {
    let known = Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String]
    XCTAssertEqual(known?.sorted(), Background.Job.allCases.map(\.id).sorted())
  }

  /// Skutočný druhý Dart spraví zálohu do priečinka a zavrie sa. Obrazovka testovanej appky medzitým len stojí.
  func test_dart_bez_obrazovky_spravi_zalohu() throws {
    try waitForScreen()
    let folder = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try fm.createDirectory(at: folder, withIntermediateDirectories: true)
    let settings = Tracking.files.appendingPathComponent("settings.json")
    let before = try? Data(contentsOf: settings)
    let secret: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword, kSecAttrService: "flutter_secure_storage_service",
      kSecAttrAccount: "backup_password",
    ]
    defer {
      try? fm.removeItem(at: folder)
      try? fm.removeItem(at: settings)
      try? before?.write(to: settings)
      SecItemDelete(secret as CFDictionary)
    }
    SecItemDelete(secret as CFDictionary)
    let add = secret.merging(
      [kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlock, kSecValueData: Data("heslo".utf8)]) { $1 }
    XCTAssertEqual(SecItemAdd(add as CFDictionary, nil), errSecSuccess)
    let weekly = ["uri": try BackupFolder(keeping: folder).uri, "folder": "test"]
    try JSONSerialization.data(withJSONObject: ["weekly": weekly]).write(to: settings)

    let queue = WorkQueue(hidden: Background.hidden, later: { _ in })
    let done = expectation(description: "záloha")
    queue.add(.init(name: "backup") {
      XCTAssertFalse($0)
      done.fulfill()
    })
    wait(for: [done], timeout: 60)
    let made = try fm.contentsOfDirectory(atPath: folder.path)
    XCTAssertEqual(made.count, 1)
    XCTAssertTrue(made.first?.hasPrefix("befitting-tyzdenna-") ?? false)
    let after = try JSONSerialization.jsonObject(with: Data(contentsOf: settings)) as? [String: Any]
    XCTAssertNotNil((after?["weekly"] as? [String: Any])?["last"])
  }

  /// Kým obrazovka dáta neotvorila, odpovedá, že prácu treba skúsiť znova.
  private func waitForScreen() throws {
    for _ in 0..<60 {
      let answer = expectation(description: "obrazovka")
      var again = true
      Background.queue.add(.init(name: "meals") {
        again = $0
        answer.fulfill()
      })
      wait(for: [answer], timeout: 30)
      if !again { return }
      RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.5))
    }
    XCTFail("Appka neotvorila dáta")
  }
}
