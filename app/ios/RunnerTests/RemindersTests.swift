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
    let today = Today(day: done ?? "", closed: done != nil)
    return plan(minutes.map { [.close: $0] } ?? [:], today, now: now)[.close] ?? []
  }

  private func plan(_ times: [Reminders.What: Int], _ today: Today, now: Date) -> [Reminders.What: [Date]] {
    Reminders.plan(times, today, now: now, calendar: calendar)
  }

  private func shown(
    _ alarm: Reminders.What, on: Set<Reminders.What>, done: Set<Reminders.What> = []
  ) -> Reminders.What? {
    Reminders.shown(at: alarm, on: on.contains, done: done.contains)
  }

  // Tri testy pravidla sú rovnaké ako v ReminderTest.kt.
  func test_splnena_pripomienka_sa_neukaze() {
    XCTAssertEqual(shown(.weigh, on: [.weigh]), .weigh)
    XCTAssertNil(shown(.weigh, on: [.weigh], done: [.weigh]))
    XCTAssertEqual(shown(.confirm, on: [.confirm]), .confirm)
    XCTAssertNil(shown(.confirm, on: [.confirm], done: [.confirm]))
  }

  func test_vecer_pride_najviac_jedna_pripomienka() {
    let both: Set<Reminders.What> = [.close, .confirm]
    XCTAssertNil(shown(.confirm, on: both))
    XCTAssertEqual(shown(.close, on: both), .confirm)
    XCTAssertEqual(shown(.close, on: both, done: [.close]), .confirm)
    XCTAssertEqual(shown(.close, on: both, done: [.confirm]), .close)
    XCTAssertNil(shown(.close, on: both, done: both))
  }

  func test_vypnute_nepotvrdene_jedla_sa_pri_uzavreti_dna_nespomenu() {
    XCTAssertEqual(shown(.close, on: [.close]), .close)
  }

  func test_nepotvrdene_jedlo_sa_pripomina_aj_v_dalsie_dni() {
    let today = Today(day: "2026-12-28", unconfirmed: 2)
    let days = plan([.confirm: 20 * 60], today, now: at(12, 28, 19))
    XCTAssertEqual(days[.confirm]?.prefix(2), [at(12, 28, 20), at(12, 29, 20)])
    XCTAssertEqual(plan([.confirm: 20 * 60], Today(day: "2026-12-28"), now: at(12, 28, 19)), [:])
  }

  func test_nepotvrdene_jedlo_pride_v_case_uzavretia_a_namiesto_neho() {
    let times: [Reminders.What: Int] = [.weigh: 450, .close: 21 * 60, .confirm: 20 * 60]
    let waiting = plan(times, Today(day: "2026-12-28", unconfirmed: 1), now: at(12, 28, 19))
    XCTAssertEqual(waiting[.confirm]?.first, at(12, 28, 21))
    XCTAssertNil(waiting[.close])
    XCTAssertLessThanOrEqual(waiting.values.joined().count, 64)
    let confirmed = plan(times, Today(day: "2026-12-28"), now: at(12, 28, 19))
    XCTAssertEqual(confirmed[.close]?.first, at(12, 28, 21))
    XCTAssertNil(confirmed[.confirm])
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
    let eggs = [Today.Favorite(id: "a-1", name: "Vajcia")]
    let old = Today(
      day: "2020-01-01", kcal: 1_900, goal: 2_100, weighed: true, closed: true, unconfirmed: 2, favorites: eggs)
    XCTAssertEqual(old.on(now), Today(day: DayKey.of(now), goal: 2_100, unconfirmed: 2, favorites: eggs))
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

final class LaunchTests: XCTestCase {
  private func what(_ url: String) -> String? { Launch.what(URL(string: url)!) }

  func test_odkazy_widgetu() {
    XCTAssertEqual(what("befitting://meal"), "meal")
    XCTAssertEqual(what("befitting://goOut"), "goOut")
    XCTAssertEqual(what("befitting://food"), "food")
    XCTAssertEqual(what("befitting://favorite/0f8c-1"), "favorite:0f8c-1")
  }

  func test_cudzi_alebo_neuplny_odkaz_nic_neotvori() {
    XCTAssertNil(what("befitting://favorite"))
    XCTAssertNil(what("befitting://favorite/"))
    XCTAssertNil(what("befitting://ine"))
    XCTAssertNil(what("https://meal"))
  }

  func test_tuknutie_na_pripomienku() {
    XCTAssertEqual(Launch.what(reminder: "close 1"), "food")
    XCTAssertEqual(Launch.what(reminder: "confirm 1"), "confirm")
    XCTAssertNil(Launch.what(reminder: "weigh 1"))
  }

  func test_plati_len_raz() {
    Launch.opened(by: "confirm")
    XCTAssertEqual(Launch.take(), "confirm")
    XCTAssertNil(Launch.take())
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
