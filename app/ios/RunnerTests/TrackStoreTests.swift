import XCTest

@testable import Runner

/// Prenesené z TrackStoreTest.kt, súbory musia byť zhodné s Androidom.
final class TrackStoreTests: XCTestCase {
  private var dir: URL!
  private var store: TrackStore!
  private let fm = FileManager.default

  override func setUpWithError() throws {
    dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try fm.createDirectory(at: dir, withIntermediateDirectories: true)
    store = TrackStore(dir)
  }

  override func tearDown() { try? fm.removeItem(at: dir) }

  private func fix(_ t: Int64, lat: Double = 10, acc: Double = 5) -> Fix {
    Fix(timeMs: t, lat: lat, lon: 20, accuracyM: acc, altitudeM: 210.5, speedMps: 1.4)
  }
  private func begin(manual: Bool = false) { store.apply(.trackBegin(startMs: 1_000, manual: manual, sport: .walk)) }
  private func end(_ kind: TrackKind, _ reason: String = "still") {
    store.apply(.trackEnd(endMs: 5_000, kind: kind, reason: reason))
  }
  private func all() throws -> [URL] { try fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) }
  private func file() throws -> URL { try XCTUnwrap(all().first { $0.pathExtension == "track" }) }
  private func text() throws -> String { try String(contentsOf: file(), encoding: .utf8) }
  private func lines() throws -> [String] { try text().split(separator: "\n").map(String.init) }
  private func tags() throws -> String { try lines().map { String($0.first!) }.joined() }

  private func resume(_ store: TrackStore) -> Snapshot? {
    let done = expectation(description: "obnova")
    var found: Snapshot?
    store.resume {
      XCTAssertTrue(Thread.isMainThread)
      found = $0
      done.fulfill()
    }
    wait(for: [done], timeout: 5)
    return found
  }
  @discardableResult private func track(_ lines: [String]) throws -> URL {
    let f = dir.appendingPathComponent("\(UUID().uuidString.lowercased()).track")
    try Data((lines.joined(separator: "\n") + "\n").utf8).write(to: f)
    return f
  }

  func test_zapise_riadky_v_poradi() throws {
    begin()
    store.apply(.trackPoint(fix(2_000)))
    store.apply(.trackPressure(timeMs: 2_500, hPa: 990.25))
    store.apply(.trackSteps(timeMs: 3_000, count: 12))
    store.apply(.stateChanged(timeMs: 4_000, state: .paused, reason: "still"))
    end(.walk)
    let l = try lines()
    XCTAssertEqual(l[0], "V;1")
    XCTAssertTrue(l[1].hasPrefix("S;1000;0;"))
    XCTAssertEqual(
      Array(l[2...]),
      ["P;2000;10.0;20.0;5.0;210.5;1.4", "B;2500;990.25", "K;3000;12", "M;4000;PAUSED;still", "E;5000;WALK;still"])
  }

  func test_bez_vysky_a_rychlosti_zostanu_polia_prazdne() throws {
    begin()
    store.apply(.trackPoint(
      Fix(timeMs: 2_000, lat: 10, lon: 20, accuracyM: 5, altitudeM: nil, speedMps: nil)))
    store.flush()
    XCTAssertEqual(try lines()[2], "P;2000;10.0;20.0;5.0;;")
  }

  func test_nazov_suboru_je_maly_uuid_ako_v_Androide() throws {
    begin()
    let name = try file().deletingPathExtension().lastPathComponent
    XCTAssertEqual(name, name.lowercased())
    XCTAssertNotNil(UUID(uuidString: name))
  }

  func test_data_su_na_disku_najneskor_po_15_sekundach() throws {
    begin()
    store.apply(.trackPoint(fix(10_000)))
    store.apply(.trackPoint(fix(26_000)))
    XCTAssertTrue(try text().contains("P;26000;"))
  }

  func test_bez_zaznamu_sa_nic_nezapise() throws {
    store.apply(.stateChanged(timeMs: 1_000, state: .candidate, reason: "system"))
    store.apply(.trackSteps(timeMs: 1_000, count: 5))
    XCTAssertTrue(try all().isEmpty)
  }

  func test_obnova_precita_zaciatok_posledny_pohyb_a_opustenie_domu() throws {
    begin(manual: true)
    store.apply(.trackPoint(fix(2_000)))
    store.apply(.trackSteps(timeMs: 20_000, count: 15))
    for i in 1...3 { store.apply(.trackPoint(fix(20_000 + Int64(i) * 5_000, lat: 10.001))) }
    store.flush()
    let s = try XCTUnwrap(resume(TrackStore(dir)))
    XCTAssertEqual(s.startMs, 1_000)
    XCTAssertTrue(s.manual)
    XCTAssertEqual(s.home.start?.timeMs, 2_000)
    XCTAssertEqual(s.lastMotionMs, 20_000)
    XCTAssertEqual(s.home.leftMs, 35_000)
  }

  func test_obnova_jazdy_na_bicykli_pozna_posledny_pohyb_z_GPS() throws {
    store.apply(.trackBegin(startMs: 1_000, manual: true, sport: .bike))
    for i in 0...4 { store.apply(.trackPoint(fix(10_000 + Int64(i) * 10_000, lat: 10 + Double(min(i, 3)) * 0.001))) }
    store.flush()
    XCTAssertEqual(try lines()[2], "A;BIKE")
    let s = try XCTUnwrap(resume(TrackStore(dir)))
    XCTAssertEqual(s.sport, .bike)
    XCTAssertEqual(s.lastMotionMs, 40_000)
  }

  func test_obnova_pozna_aj_zaciatok_z_WiFi() throws {
    begin()
    store.apply(.trackRough(fix(2_000, acc: 20)))
    store.flush()
    XCTAssertTrue(try lines().contains("N;2000;10.0;20.0;20.0"))
    let home = try XCTUnwrap(resume(TrackStore(dir))).home
    XCTAssertEqual(home.start?.timeMs, 2_000)
    XCTAssertNil(home.firstGpsMs)
  }

  func test_pohyb_bez_GPS_nema_v_subore_ziadnu_polohu() throws {
    begin()
    store.apply(.trackPoint(fix(2_000, acc: 90)))
    store.apply(.trackRough(fix(2_500)))
    store.apply(.trackSteps(timeMs: 3_000, count: 12))
    end(.unplaced)
    XCTAssertEqual(try tags(), "VSKE")
  }

  func test_obnova_pokracuje_v_tom_istom_subore_aj_po_useknutom_riadku() throws {
    begin()
    store.apply(.trackSteps(timeMs: 20_000, count: 15))
    store.flush()
    let h = try FileHandle(forWritingTo: file())
    h.seekToEndOfFile()
    h.write(Data("P;25000;10.0;2".utf8))
    try h.close()
    let again = TrackStore(dir)
    XCTAssertNotNil(resume(again))
    again.apply(.trackPoint(fix(30_000)))
    again.apply(.trackEnd(endMs: 31_000, kind: .walk, reason: "still"))
    XCTAssertTrue(try lines().contains("P;30000;10.0;20.0;5.0;210.5;1.4"))
    XCTAssertNil(resume(TrackStore(dir)))
  }

  func test_uzavreta_trasa_sa_neobnovuje() {
    begin()
    end(.walk)
    XCTAssertNil(resume(TrackStore(dir)))
  }

  func test_ukonceny_zaznam_spozna_z_konca_dlheho_suboru_aj_po_orezani_a_rozdeleni() throws {
    let long = ["V;1", "S;0;0;60"] + (0..<20_000).map { "K;\($0 * 1000);2" }
    try track(long + ["E;20000000;WALK;still", "D;0;9000000;\(UUID().uuidString)", "T;1000;8000000"])
    XCTAssertNil(resume(store))
    let open = try track(long)
    XCTAssertEqual(resume(store)?.lastMotionMs, 19_999_000)
    XCTAssertTrue(try String(contentsOf: open, encoding: .utf8).hasSuffix("\n\n"))
  }

  func test_vysky_terenu_pred_koncom_zaznamu_nevadia() throws {
    // Appka ich pripisuje tesne pred koniec, pri dlhej trase vyplnia celý čítaný koniec súboru.
    let walk = ["V;1", "S;0;0;60", "P;1000;10.0;20.0;5.0;;"]
    let heights = (0..<2_000).map { "Z;\($0 * 1000);\(200 + $0 % 50).5" }
    XCTAssertGreaterThan(heights.joined(separator: "\n").utf8.count, 2 * TrackStore.tail)
    let f = try track(walk + heights + ["E;2000000;WALK;still"])
    let before = try Data(contentsOf: f)
    XCTAssertNil(resume(store))
    XCTAssertEqual(try Data(contentsOf: f), before)
    try track(walk + heights + ["E;2000000;WALK;still", "D;0;900000;\(UUID().uuidString)", "T;1000;800000"])
    XCTAssertNil(resume(store))
    try track(walk + ["K;5000;3"] + heights)
    XCTAssertEqual(resume(store)?.lastMotionMs, 5_000)
  }

  func test_useknuty_riadok_na_zaciatku_citaneho_konca_nie_je_koniec_zaznamu() throws {
    // Pri každej dĺžke výplne sa čítanie začne inde, raz aj uprostred „IDLE;“.
    for pad in 0...40 {
      let f = try track(["V;1", "S;0;0;60", "M;1;IDLE;" + String(repeating: "x", count: TrackStore.tail - 40 + pad)])
      XCTAssertNotNil(resume(TrackStore(dir)), "\(pad)")
      try fm.removeItem(at: f)
    }
  }

  func test_zaznam_preruseny_padom_najde_medzi_ukoncenymi_a_pokracuje_v_nom() throws {
    for i in 0..<50 { try track(["V;1", "S;\(i);0;60", "E;\(i + 1);WALK;still"]) }
    let before = Set(try all())
    begin(manual: true)
    store.apply(.trackSteps(timeMs: 20_000, count: 15))
    store.flush()
    let broken = try XCTUnwrap(all().first { !before.contains($0) })
    let again = TrackStore(dir)
    let s = try XCTUnwrap(resume(again))
    XCTAssertEqual(s.startMs, 1_000)
    XCTAssertTrue(s.manual)
    again.apply(.trackPoint(fix(30_000)))
    again.apply(.trackEnd(endMs: 31_000, kind: .walk, reason: "still"))
    XCTAssertEqual(try all().count, 51)
    let l = try String(contentsOf: broken, encoding: .utf8).split(separator: "\n")
    XCTAssertEqual(l.suffix(3), ["K;20000;15", "P;30000;10.0;20.0;5.0;210.5;1.4", "E;31000;WALK;still"])
  }

  func test_subor_ktory_sa_neda_precitat_nezmaze() throws {
    let f = try track(["V;1", "S;0;0;60", "K;1000;2"])
    try fm.setAttributes([.posixPermissions: 0], ofItemAtPath: f.path)
    XCTAssertNil(resume(store))
    XCTAssertTrue(fm.fileExists(atPath: f.path))
    try fm.setAttributes([.posixPermissions: 0o644], ofItemAtPath: f.path)
    XCTAssertNotNil(resume(store))
  }

  func test_prazdny_subor_po_pade_zmaze() throws {
    let f = dir.appendingPathComponent("\(UUID().uuidString.lowercased()).track")
    try Data().write(to: f)
    XCTAssertNil(resume(store))
    XCTAssertFalse(fm.fileExists(atPath: f.path))
  }

  func test_pohyb_doma_nema_v_subore_polohu_ani_tlak() throws {
    begin()
    store.apply(.trackPoint(fix(2_000)))
    store.apply(.trackPressure(timeMs: 2_500, hPa: 990))
    store.apply(.trackSteps(timeMs: 3_000, count: 12))
    end(.indoor)
    XCTAssertEqual(try tags(), "VSKE")
  }

  func test_rozhodnutie_o_rucnom_zazname() throws {
    begin(manual: true)
    store.apply(.trackPoint(fix(2_000)))
    end(.ask, "user")
    let id = try file().deletingPathExtension().lastPathComponent
    store.decide(id, keep: true)
    XCTAssertTrue(try text().contains("E;5000;WALK;user"))
    XCTAssertTrue(try text().contains("P;2000;"))
    store.decide(id, keep: false)
    XCTAssertTrue(try text().contains("E;5000;INDOOR;user"))
    XCTAssertFalse(try text().contains("P;2000;"))
  }

  func test_zmazanie_prijme_len_identifikator_trasy() throws {
    begin()
    end(.walk)
    let outside = dir.deletingLastPathComponent().appendingPathComponent("x.track")
    try Data("a".utf8).write(to: outside)
    store.delete("../x")
    XCTAssertTrue(fm.fileExists(atPath: outside.path))
    try fm.removeItem(at: outside)
    store.delete(try file().deletingPathExtension().lastPathComponent)
    XCTAssertTrue(try all().isEmpty)
  }

  func test_trasu_v_kosi_nevidi() throws {
    let id = UUID().uuidString.lowercased()
    let trash = dir.appendingPathComponent("\(id).1766900000000.trash")
    let text = "V;1\nS;1000;1;60\nP;2000;10.0;20.0;5.0;;\n"
    try Data(text.utf8).write(to: trash)
    XCTAssertNil(resume(store))
    store.decide(id, keep: false)
    store.delete(id)
    XCTAssertEqual(try String(contentsOf: trash, encoding: .utf8), text)
  }

  func test_zaznam_si_zmazany_priecinok_vytvori() throws {
    try fm.removeItem(at: dir)
    XCTAssertNil(resume(store))
    begin()
    end(.walk)
    XCTAssertEqual(try tags(), "VSE")
  }

  func test_rozbehnuty_zaznam_sa_zmazat_neda() throws {
    begin()
    store.delete(try file().deletingPathExtension().lastPathComponent)
    XCTAssertEqual(try all().count, 1)
  }
}
