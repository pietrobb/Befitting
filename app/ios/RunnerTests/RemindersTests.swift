import XCTest

@testable import Runner

final class RemindersTests: XCTestCase {
  private var calendar: Calendar = {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Bratislava")!
    return c
  }()

  private func at(_ month: Int, _ day: Int, _ hour: Int, _ min: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: min))!
  }

  private func plan(_ minutes: Int?, done: String? = nil, now: Date) -> [Date] {
    Reminders.plan(minutes: minutes, doneDay: done, now: now, calendar: calendar)
  }

  func test_vypnuta_pripomienka_nic_nenaplanuje() {
    XCTAssertEqual(plan(nil, now: at(12, 28, 7)), [])
  }

  func test_dnes_este_len_pride() {
    let days = plan(8 * 60, now: at(12, 28, 7))
    XCTAssertEqual(days.prefix(2), [at(12, 28, 8), at(12, 29, 8)])
  }

  func test_dnesny_cas_uz_presiel() {
    XCTAssertEqual(plan(8 * 60, now: at(12, 28, 8, 1)).first, at(12, 29, 8))
  }

  func test_splnena_sa_dnes_neukaze_ale_zajtra_ano() {
    XCTAssertEqual(plan(20 * 60, done: "2026-12-28", now: at(12, 28, 19)).first, at(12, 29, 20))
  }

  func test_vcera_splnena_dnesok_neovplyvni() {
    XCTAssertEqual(plan(20 * 60, done: "2026-12-27", now: at(12, 28, 19)).first, at(12, 28, 20))
  }

  func test_po_polnoci_patri_este_k_predoslemu_dnu() {
    // Deň sa končí o 4:00, pripomienka o 1:00 teda patrí ku dňu, ktorý je už uzavretý.
    XCTAssertEqual(plan(60, done: "2026-12-28", now: at(12, 28, 23)).first, at(12, 30, 1))
  }

  func test_cas_zostane_rovnaky_aj_po_zmene_casu() {
    let days = plan(8 * 60, now: at(10, 24, 7))
    XCTAssertTrue(days.allSatisfy { calendar.component(.hour, from: $0) == 8 })
  }

  /// Systém drží najviac 64 naplánovaných upozornení jednej appky.
  func test_obe_pripomienky_sa_zmestia_do_limitu_systemu() {
    XCTAssertLessThanOrEqual(2 * plan(8 * 60, now: at(12, 28, 7)).count, 64)
  }

  func test_den_sa_konci_o_stvrtej() {
    XCTAssertEqual(DayKey.of(at(12, 28, 3, 59), calendar), "2026-12-27")
    XCTAssertEqual(DayKey.of(at(12, 28, 4), calendar), "2026-12-28")
    XCTAssertEqual(DayKey.of(at(1, 1, 2), calendar), "2025-12-31")
  }
}

final class TodayTests: XCTestCase {
  private let now = Date()

  func test_vcerajsie_jedlo_sa_vo_widgete_neukaze_ale_ciel_ano() {
    let old = Today(day: "2020-01-01", kcal: 1_900, goal: 2_100, weighed: true, closed: true)
    XCTAssertEqual(old.on(now), Today(day: DayKey.of(now), goal: 2_100))
  }

  func test_dnesok_sa_nemeni() {
    let today = Today(day: DayKey.of(now), kcal: 640, goal: 2_100, weighed: true, closed: false)
    XCTAssertEqual(today.on(now), today)
  }

  func test_den_widgetu_sa_konci_o_stvrtej() {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = TimeZone(identifier: "Europe/Bratislava")!
    func at(_ day: Int, _ hour: Int) -> Date { c.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))! }
    XCTAssertEqual(DayKey.end(after: at(28, 15), c), at(29, 4))
    XCTAssertEqual(DayKey.end(after: at(28, 2), c), at(28, 4))
  }

  func test_tisicky_oddeli_pevna_medzera() {
    XCTAssertEqual(Today.grouped(0), "0")
    XCTAssertEqual(Today.grouped(640), "640")
    XCTAssertEqual(Today.grouped(1_240), "1\u{00A0}240")
    XCTAssertEqual(Today.grouped(12_345), "12\u{00A0}345")
  }
}

final class LanguageTests: XCTestCase {
  override func tearDown() { shared.removeObject(forKey: "language") }

  func test_texty_su_v_jazyku_zvolenom_v_appke() {
    Language.save("sk")
    XCTAssertEqual(Language.text("remind_weigh"), "Dnešná váha")
    XCTAssertEqual(Language.text("widget_goal", "2 100"), "dnes z 2 100")
    Language.save("zh")
    XCTAssertEqual(Language.text("remind_weigh"), "今天的体重")
  }

  func test_neznamy_jazyk_ukaze_anglictinu() {
    Language.save("xx")
    XCTAssertEqual(Language.text("remind_weigh"), "Today's weight")
  }
}
