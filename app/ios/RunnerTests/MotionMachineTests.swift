import XCTest

@testable import Runner

private let MIN: Int64 = 60_000

/// Simulovaný svet: čas, poloha na vymyslenej priamke a kroky. Prenesené z MotionMachineTest.kt.
private final class Sim {
  let m: MotionMachine
  var t: Int64 = 1_000_000
  var north = 0.0
  var effects: [Effect] = []

  init(_ m: MotionMachine = MotionMachine()) { self.m = m }

  func add(_ e: [Effect]) { effects += e }

  func fix(_ accuracy: Double = 5, atNorth: Double? = nil, at time: Int64? = nil) -> Fix {
    Fix(
      timeMs: time ?? t, lat: 10 + (atNorth ?? north) / 111_195, lon: 20, accuracyM: accuracy,
      altitudeM: nil, speedMps: nil)
  }

  /// Pohyb danou rýchlosťou a kadenciou; krokomer hlási každých 5 s, GPS každých 5 s.
  func move(_ ms: Int64, _ speed: Double, _ stepsPerSec: Double, accuracy: Double = 5, gps: Bool = true) {
    var carry = 0.0
    let end = t + ms
    while t < end {
      t += 5_000
      north += speed * 5
      carry += stepsPerSec * 5
      let n = Int(carry)
      carry -= Double(n)
      if n > 0 { add(m.onSteps(t, n)) }
      if gps && m.sensorsWanted { add(m.onFix(fix(accuracy))) }
      add(m.onTick(t))
    }
  }

  func walk(_ ms: Int64) { move(ms, 1.4, 1.8) }
  func still(_ ms: Int64) { move(ms, 0, 0) }

  /// Chôdza bez GPS, približná poloha príde každých 30 s.
  func roughWalk(_ ms: Int64, _ speed: Double, accuracy: Double = 20) {
    for _ in 0..<(ms / 30_000) {
      move(30_000, speed, 1.8, gps: false)
      add(m.onRoughFix(fix(accuracy)))
    }
  }

  var ends: [(endMs: Int64, kind: TrackKind, reason: String)] {
    effects.compactMap { if case .trackEnd(let e, let k, let r) = $0 { return (e, k, r) } else { return nil } }
  }
  var end: (endMs: Int64, kind: TrackKind, reason: String)? { ends.count == 1 ? ends[0] : nil }
  var begins: [(startMs: Int64, manual: Bool, sport: Sport)] {
    effects.compactMap { if case .trackBegin(let s, let m, let p) = $0 { return (s, m, p) } else { return nil } }
  }
  var points: [Fix] {
    effects.compactMap { if case .trackPoint(let f) = $0 { return f } else { return nil } }
  }
}

final class MotionMachineTests: XCTestCase {
  private func ride(_ sport: Sport, _ m: MotionMachine = MotionMachine()) -> Sim {
    let s = Sim(m)
    s.add(m.onManualStart(s.t, sport))
    return s
  }

  func test_v_pokoji_je_GPS_vypnute_a_jednotlive_kroky_nic_nespustia() {
    let s = Sim()
    _ = s.m.onSteps(s.t, 5)
    s.still(10 * MIN)
    XCTAssertEqual(s.m.state, .idle)
    XCTAssertFalse(s.m.sensorsWanted)
    XCTAssertTrue(s.effects.isEmpty)
  }

  func test_hlasenie_chodze_zapne_overenie() {
    let s = Sim()
    s.add(s.m.onWalkingHint(s.t))
    XCTAssertEqual(s.m.state, .candidate)
    XCTAssertTrue(s.m.sensorsWanted)
    XCTAssertTrue(s.begins.isEmpty)
  }

  func test_samotne_kroky_zapnu_overenie_aj_bez_hlasenia_systemu() {
    let s = Sim()
    s.walk(20_000)
    XCTAssertEqual(s.m.state, .candidate)
  }

  func test_zaznam_zacne_po_100_m_a_obsahuje_aj_body_z_overovania() {
    let s = Sim()
    let t0 = s.t
    s.add(s.m.onWalkingHint(t0))
    s.walk(90_000)  // 126 m za 90 s, teda skôr než 2 min
    XCTAssertEqual(s.m.state, .recording)
    XCTAssertEqual(s.begins.map(\.startMs), [t0])
    XCTAssertEqual(s.points.first?.timeMs, t0 + 5_000)
  }

  func test_zaznam_zacne_po_2_minutach_aj_bez_vzdialenosti() {
    let s = Sim()
    s.add(s.m.onWalkingHint(s.t))
    s.move(115_000, 0, 1.5)
    XCTAssertEqual(s.m.state, .candidate)
    s.move(10_000, 0, 1.5)
    XCTAssertEqual(s.m.state, .recording)
  }

  func test_po_minute_chodze_a_zastaveni_sa_zaznam_nezacne() {
    let s = Sim()
    s.add(s.m.onWalkingHint(s.t))
    s.move(70_000, 0, 1.5)
    s.still(70_000)
    XCTAssertEqual(s.m.state, .idle)
    XCTAssertTrue(s.begins.isEmpty)
  }

  func test_plany_poplach_sa_vrati_do_pokoja_bez_zaznamu() {
    let s = Sim()
    s.add(s.m.onWalkingHint(s.t))
    s.walk(20_000)
    s.still(70_000)
    XCTAssertEqual(s.m.state, .idle)
    XCTAssertFalse(s.m.sensorsWanted)
    XCTAssertTrue(s.begins.isEmpty)
  }

  func test_po_planom_poplachu_sa_chodza_znova_rozpozna_z_krokov() {
    let s = Sim()
    s.add(s.m.onWalkingHint(s.t))
    s.walk(20_000)
    s.still(2 * MIN)
    XCTAssertEqual(s.m.state, .idle)
    s.walk(3 * MIN)
    XCTAssertEqual(s.m.state, .recording)
  }

  func test_po_5_min_bez_pohybu_pauza_a_GPS_vypnute() {
    let s = Sim()
    s.walk(10 * MIN)
    s.still(5 * MIN - 10_000)
    XCTAssertEqual(s.m.state, .recording)
    s.still(20_000)
    XCTAssertEqual(s.m.state, .paused)
    XCTAssertFalse(s.m.sensorsWanted)
  }

  func test_z_pauzy_pokracuje_ten_isty_zaznam() {
    let s = Sim()
    s.walk(10 * MIN)
    s.still(7 * MIN)
    s.walk(MIN)
    XCTAssertEqual(s.m.state, .recording)
    XCTAssertTrue(s.m.sensorsWanted)
    XCTAssertEqual(s.begins.count, 1)
    XCTAssertTrue(s.ends.isEmpty)
  }

  func test_po_10_min_bez_pohybu_sa_trasa_ulozi_s_koncom_pri_poslednom_kroku() {
    let s = Sim()
    s.walk(12 * MIN)
    let lastStep = s.t
    s.still(11 * MIN)
    XCTAssertEqual(s.m.state, .idle)
    XCTAssertEqual(s.end?.kind, .walk)
    XCTAssertEqual(s.end?.endMs, lastStep)
  }

  func test_oneskoreny_tik_ukonci_zaznam_aj_bez_medzistavu_pauzy() {
    let s = Sim()
    s.walk(12 * MIN)
    s.t += 30 * MIN
    s.add(s.m.onTick(s.t))
    XCTAssertEqual(s.m.state, .idle)
    XCTAssertNotNil(s.end)
  }

  func test_beh_sa_zaznamena() {
    let s = Sim()
    s.move(12 * MIN, 5, 2.9)
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .walk)
  }

  func test_jazda_autom_nie_je_chodza_ani_po_mylnom_hlaseni() {
    let s = Sim()
    s.add(s.m.onWalkingHint(s.t))
    s.move(20 * MIN, 14, 0)
    XCTAssertEqual(s.m.state, .idle)
    XCTAssertTrue(s.begins.isEmpty)
  }

  func test_autobus_s_obcasnymi_falosnymi_krokmi_nie_je_chodza() {
    let s = Sim()
    s.move(20 * MIN, 8, 0.8)
    XCTAssertTrue(s.begins.isEmpty)
  }

  func test_bicykel_nie_je_chodza() {
    let s = Sim()
    s.move(20 * MIN, 5, 1)
    XCTAssertTrue(s.begins.isEmpty)
  }

  func test_chodza_k_autu_sa_ulozi_a_jazda_sa_odreze() {
    let s = Sim()
    s.walk(12 * MIN)
    let lastStep = s.t
    s.move(5 * MIN, 14, 0)
    XCTAssertEqual(s.end?.reason, "vehicle")
    XCTAssertEqual(s.end?.endMs, lastStep)
    XCTAssertEqual(s.end?.kind, .walk)
    XCTAssertEqual(s.m.state, .idle)
  }

  func test_hlasenie_vozidla_pocas_skutocnej_chodze_zaznam_neukonci() {
    let s = Sim()
    s.walk(5 * MIN)
    s.add(s.m.onVehicleHint(s.t))
    XCTAssertEqual(s.m.state, .recording)
  }

  func test_hlasenie_vozidla_bez_krokov_zaznam_ukonci() {
    let s = Sim()
    s.walk(5 * MIN)
    s.still(MIN)
    s.add(s.m.onVehicleHint(s.t))
    XCTAssertNotNil(s.end)
  }

  func test_jednorazovy_skok_GPS_zaznam_neukonci() {
    let s = Sim()
    s.walk(5 * MIN)
    s.t += 5_000
    s.add(s.m.onFix(s.fix(atNorth: s.north + 900)))
    s.walk(5 * MIN)
    XCTAssertEqual(s.m.state, .recording)
    XCTAssertTrue(s.ends.isEmpty)
  }

  func test_10_min_po_dome_je_pohyb_doma_bez_trasy() {
    let s = Sim()
    for i in 0..<60 { s.move(10_000, i % 2 == 0 ? 0.8 : -0.8, 1.5, accuracy: 20) }
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .indoor)
  }

  func test_nepresne_body_a_kratky_skok_neurobia_z_pohybu_doma_prechadzku() {
    let s = Sim()
    s.move(5 * MIN, 0, 1.5, accuracy: 20)
    for _ in 0..<20 { s.t += 5_000; s.add(s.m.onFix(s.fix(80, atNorth: 300))) }
    for _ in 0..<2 { s.t += 5_000; s.add(s.m.onFix(s.fix(20, atNorth: 70))) }
    s.move(5 * MIN, 0, 1.5, accuracy: 20)
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .indoor)
  }

  func test_vzdialenost_prejdena_az_autom_nerobi_z_pohybu_doma_prechadzku() {
    let s = Sim()
    s.move(4 * MIN, 0, 1.5)
    s.move(5 * MIN, 14, 0)
    XCTAssertEqual(s.end?.kind, .indoor)
  }

  func test_idem_von_zaznamenava_hned() {
    let s = Sim()
    s.add(s.m.onManualStart(s.t))
    XCTAssertEqual(s.m.state, .recording)
    XCTAssertEqual(s.begins.map(\.manual), [true])
  }

  func test_idem_von_bez_opustenia_domu_sa_pred_zahodenim_pyta() {
    let s = Sim()
    s.add(s.m.onManualStart(s.t))
    s.move(5 * MIN, 0, 1.5)
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .ask)
  }

  func test_rucne_ukoncenie() {
    let s = Sim()
    s.add(s.m.onManualStart(s.t))
    s.walk(5 * MIN)
    s.add(s.m.onManualStop(s.t))
    XCTAssertEqual(s.end?.reason, "user")
    XCTAssertEqual(s.end?.endMs, s.t)
    XCTAssertEqual(s.end?.kind, .walk)
  }

  func test_zvoleny_bicykel_sa_zaznamena_cely_aj_bez_krokov() {
    let s = ride(.bike)
    s.move(30 * MIN, 7, 0)
    XCTAssertEqual(s.m.state, .recording)
    s.add(s.m.onVehicleHint(s.t))
    XCTAssertEqual(s.m.state, .recording)
    let stop = s.t
    s.still(12 * MIN)
    XCTAssertEqual(s.begins.map(\.sport), [.bike])
    XCTAssertEqual(s.end?.reason, "still")
    XCTAssertEqual(s.end?.kind, .walk)
    XCTAssertTrue((0...MIN).contains((s.end?.endMs ?? 0) - stop))
  }

  func test_jazda_po_pauze_pokracuje_v_tom_istom_zazname() {
    let s = ride(.scooter)
    s.move(5 * MIN, 4, 0)
    s.still(8 * MIN)
    XCTAssertEqual(s.m.state, .paused)
    XCTAssertTrue(s.m.sensorsWanted)
    s.move(2 * MIN, 4, 0)
    XCTAssertEqual(s.m.state, .recording)
    XCTAssertTrue(s.ends.isEmpty)
  }

  func test_bicykel_sa_ukonci_sam_aj_v_telefone_bez_krokomera() {
    let s = ride(.bike, MotionMachine(hasSteps: false))
    s.move(5 * MIN, 5, 0)
    s.still(12 * MIN)
    XCTAssertNotNil(s.end)
  }

  func test_rychla_jazda_autom_zaznam_bicykla_ukonci() {
    let s = ride(.bike)
    s.move(10 * MIN, 6, 0)
    let car = s.t
    s.move(5 * MIN, 30, 0)
    XCTAssertEqual(s.end?.reason, "vehicle")
    XCTAssertTrue((-MIN...MIN).contains((s.end?.endMs ?? 0) - car))
  }

  func test_skakanie_GPS_zaznam_bicykla_nepredlzi() {
    let s = ride(.bike)
    s.move(5 * MIN, 5, 0)
    for _ in 0..<12 { s.still(MIN); s.add(s.m.onFix(s.fix(20, atNorth: s.north + 80))) }
    XCTAssertNotNil(s.end)
  }

  func test_po_bicykli_sa_chodza_zas_pozna_z_krokov() {
    let s = ride(.bike)
    s.move(5 * MIN, 5, 0)
    s.add(s.m.onManualStop(s.t))
    s.walk(3 * MIN)
    XCTAssertEqual(s.begins.map(\.sport), [.bike, .walk])
  }

  func test_bez_senzora_krokov_rucny_zaznam_sam_neskonci() {
    let s = Sim(MotionMachine(hasSteps: false))
    s.add(s.m.onManualStart(s.t))
    s.move(30 * MIN, 1.4, 0)
    XCTAssertEqual(s.m.state, .recording)
  }

  func test_obnova_po_pade_pokracuje_v_zazname() {
    let s = Sim()
    let home = HomeRadius()
    home.add(s.fix())
    for _ in 0..<3 { home.add(s.fix(atNorth: 200, at: s.t - 15 * MIN)) }
    let snap = Snapshot(
      startMs: s.t - 20 * MIN, manual: false, home: home, lastMotionMs: s.t - 30_000, sport: .walk)
    s.add(s.m.restore(snap, s.t))
    XCTAssertEqual(s.m.state, .recording)
    XCTAssertTrue(s.begins.isEmpty)
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .walk)
  }

  func test_obnova_po_dlhom_vypadku_zaznam_uzavrie() {
    let s = Sim()
    let last = s.t - 60 * MIN
    let snap = Snapshot(
      startMs: last - 20 * MIN, manual: false, home: HomeRadius(), lastMotionMs: last, sport: .walk)
    s.add(s.m.restore(snap, s.t))
    XCTAssertEqual(s.m.state, .idle)
    XCTAssertEqual(s.end?.endMs, last)
    XCTAssertEqual(s.end?.kind, .unplaced)
  }

  func test_bez_akejkolvek_polohy_sa_netvrdi_ze_to_bolo_doma() {
    let s = Sim()
    s.move(12 * MIN, 1.4, 1.8, gps: false)
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .unplaced)
  }

  func test_poloha_len_z_WiFi_na_jednom_mieste_je_pohyb_doma() {
    let s = Sim()
    s.roughWalk(12 * MIN, 0)
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .indoor)
  }

  func test_prechadzka_s_polohou_len_zo_sieti_je_pohyb_bez_GPS_nie_trasa() {
    let s = Sim()
    s.roughWalk(12 * MIN, 1.4)
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .unplaced)
    XCTAssertFalse(s.points.contains { $0.accuracyM == 20 })
  }

  func test_zaciatok_z_WiFi_odhali_odchod_aj_ked_GPS_chyti_az_na_ulici() {
    let s = Sim()
    s.roughWalk(3 * MIN, 0)
    s.move(90_000, 1.4, 1.8, gps: false)
    s.move(30_000, 0, 1.8)  // Ďalej sa už od miesta, kde GPS chytilo, nevzdiali.
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .walk)
  }

  func test_nepresna_WiFi_poloha_doma_neurobi_prechadzku() {
    let s = Sim()
    s.roughWalk(3 * MIN, 0, accuracy: 40)
    s.north += 60  // GPS ukazuje inde, ale v rámci odchýlky Wi-Fi.
    s.move(5 * MIN, 0, 1.5, accuracy: 20)
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .indoor)
  }

  func test_prestahovany_router_so_starou_adresou_neurobi_prechadzku() {
    let s = Sim()
    s.move(20_000, 0, 1.8, gps: false)
    s.add(s.m.onRoughFix(s.fix(20, atNorth: 40_000)))
    s.move(8 * MIN, 0, 1.5)
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .indoor)
  }

  func test_stara_a_hruba_poloha_zo_sieti_sa_nepouzije() {
    let s = Sim()
    s.move(20_000, 0, 1.8, gps: false)
    XCTAssertEqual(s.m.state, .candidate)
    s.add(s.m.onRoughFix(s.fix(20, at: s.t - 10 * MIN)))
    s.add(s.m.onRoughFix(s.fix(800)))
    s.move(8 * MIN, 0, 1.5, gps: false)
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .unplaced)
  }

  func test_idem_von_bez_GPS_sa_nepyta_na_trasu_ktora_nie_je() {
    let s = Sim()
    s.add(s.m.onManualStart(s.t))
    s.roughWalk(5 * MIN, 0)
    s.still(11 * MIN)
    XCTAssertEqual(s.end?.kind, .unplaced)
  }
}
