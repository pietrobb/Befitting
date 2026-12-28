import XCTest

@testable import Runner

final class StepDaysTests: XCTestCase {
  private var calendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Bratislava")!
    return c
  }()

  private func at(_ day: Int, _ hour: Int) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
  }

  func test_pyta_sa_na_dni_od_stvrtej_do_stvrtej_za_posledny_tyzden() {
    let w = StepDays().windows(now: at(28, 15), calendar)
    XCTAssertEqual(w.map(\.day), (22...28).map { "2026-12-\($0)" })
    XCTAssertEqual(w.last?.from, at(28, 4))
    XCTAssertEqual(w.last?.to, at(28, 15))
    XCTAssertEqual(w[5].from, at(27, 4))
    XCTAssertEqual(w[5].to, at(28, 4))
  }

  func test_po_polnoci_je_este_predosly_den() {
    XCTAssertEqual(StepDays().windows(now: at(28, 2), calendar).last?.day, "2026-12-27")
  }

  func test_opakovane_zistenie_nic_nezdvoji() {
    var s = StepDays()
    s.record("2026-12-28", 100)
    s.record("2026-12-28", 100)
    XCTAssertEqual(s.days["2026-12-28"], 100)
  }

  /// Systém si pamätá len 7 dní, z najstaršieho dňa sa postupne vracia menej.
  func test_starsi_den_sa_neubera() {
    var s = StepDays()
    s.record("2026-12-22", 8_000)
    s.record("2026-12-22", 1_200)
    XCTAssertEqual(s.days["2026-12-22"], 8_000)
  }

  func test_den_bez_krokov_sa_nezapise() {
    var s = StepDays()
    s.record("2026-12-28", 0)
    XCTAssertTrue(s.days.isEmpty)
  }

  func test_po_zmazani_sa_stare_kroky_nevratia() {
    var s = StepDays()
    s.record("2026-12-28", 5_000)
    s.forget(now: at(28, 12))
    XCTAssertTrue(s.days.isEmpty)
    let w = s.windows(now: at(28, 15), calendar)
    XCTAssertEqual(w.map(\.day), ["2026-12-28"])
    XCTAssertEqual(w.first?.from, at(28, 12))
  }
}

final class WalkHistoryTests: XCTestCase {
  private let minute: Int64 = 60_000

  /// Kroky po minútach, posledná minúta sa končí teraz.
  private func history(_ perMinute: [Int]) -> WalkHistory {
    WalkHistory(startMs: 0, perMinute: perMinute)
  }

  func test_bez_krokov_nie_je_chodza() {
    XCTAssertNil(history([0, 0, 0, 0]).walkStartMs)
  }

  func test_zaciatok_je_prva_minuta_suvislej_chodze() {
    XCTAssertEqual(history([0, 5, 0, 90, 110, 100, 105]).walkStartMs, 3 * minute)
  }

  func test_kratke_zastavenie_chodzu_neprerusi() {
    XCTAssertEqual(history([0, 100, 100, 0, 0, 100, 100]).walkStartMs, 1 * minute)
  }

  func test_starsia_chodza_pred_dlhsou_prestavkou_sa_nepripoji() {
    XCTAssertEqual(history([100, 100, 0, 0, 0, 100, 100]).walkStartMs, 5 * minute)
  }

  func test_kto_uz_stoji_nejde() {
    XCTAssertNil(history([100, 100, 100, 0, 0, 0]).walkStartMs)
  }

  func test_par_krokov_za_minutu_nie_je_chodza() {
    XCTAssertNil(history([10, 12, 8, 15]).walkStartMs)
  }

  func test_kroky_sa_rozlozia_po_piatich_sekundach_a_ziadny_sa_nestrati() {
    let spread = history([0, 100, 7]).steps(from: minute)
    XCTAssertEqual(spread.reduce(0) { $0 + $1.count }, 107)
    XCTAssertTrue(spread.allSatisfy { $0.timeMs > minute && $0.timeMs <= 3 * minute && $0.count > 0 })
    XCTAssertEqual(spread.map(\.timeMs), spread.map(\.timeMs).sorted())
    XCTAssertTrue(spread.prefix(12).allSatisfy { (8...9).contains($0.count) })
  }

  /// iOS appku zobudí až po stovkách metrov. Záznam sa má začať tam, kde sa začala chôdza.
  func test_zobudena_appka_dopocita_zaciatok_prechadzky() {
    let m = MotionMachine()
    let h = history([0, 0, 95, 105, 100, 110, 100])
    let effects = m.replay(h)
    XCTAssertEqual(m.state, .recording)
    XCTAssertEqual(effects.first, .stateChanged(timeMs: 2 * minute, state: .candidate, reason: "system"))
    XCTAssertTrue(effects.contains(.trackBegin(startMs: 2 * minute, manual: false, sport: .walk)))
    let steps = effects.reduce(0) { if case .trackSteps(_, let n) = $1 { return $0 + n } else { return $0 } }
    XCTAssertEqual(steps, 510)
  }

  /// Kto trasu ukončí a kráča ďalej, nesmie ju mať uloženú dvakrát.
  func test_dohladava_sa_len_po_konci_poslednej_trasy() {
    let now = 100 * minute
    XCTAssertEqual(WalkHistory.searchFrom(now: now, lastEndMs: 0), 60 * minute)
    XCTAssertEqual(WalkHistory.searchFrom(now: now, lastEndMs: 95 * minute), 95 * minute)
  }

  func test_zobudenie_v_aute_zaznam_nezacne() {
    let m = MotionMachine()
    XCTAssertTrue(m.replay(history([0, 3, 0, 0, 4, 0])).isEmpty)
    XCTAssertEqual(m.state, .idle)
  }

  /// Pád počas prechádzky: kroky, ktoré medzitým telefón napočítal, záznam udržia.
  func test_vypadok_uprostred_prechadzky_sa_doplni_z_krokov() {
    let m = MotionMachine()
    let home = HomeRadius()
    let snap = Snapshot(startMs: -30 * minute, manual: true, home: home, lastMotionMs: 0, sport: .walk)
    let effects = m.restore(snap, history: history(Array(repeating: 100, count: 25)), now: 25 * minute)
    XCTAssertEqual(m.state, .recording)
    XCTAssertFalse(effects.contains { if case .trackEnd = $0 { return true } else { return false } })
  }

  func test_vypadok_po_skonceni_prechadzky_ju_uzavrie_pri_poslednom_kroku() {
    let m = MotionMachine()
    let snap = Snapshot(startMs: -30 * minute, manual: false, home: HomeRadius(), lastMotionMs: 0, sport: .walk)
    let effects = m.restore(
      snap, history: history([100, 100, 100] + Array(repeating: 0, count: 40)), now: 43 * minute)
    XCTAssertEqual(m.state, .idle)
    XCTAssertTrue(effects.contains(.trackEnd(endMs: 3 * minute, kind: .unplaced, reason: "still")))
  }
}
