import XCTest

@testable import Runner

final class HealthTests: XCTestCase {
  private let zone = TimeZone(identifier: "Europe/Bratislava")!

  private func at(_ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
    var c = Calendar(identifier: .gregorian)
    c.timeZone = zone
    return c.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
  }

  private func span(_ from: Date, _ to: Date) -> DateInterval { DateInterval(start: from, end: to) }

  private var night: DateInterval { ShiftedDay.night.days("2026-05-04", "2026-05-04", zone)[0].time }

  func test_den_krokov_sa_zacina_o_stvrtej() {
    let days = ShiftedDay.active.days("2026-04-29", "2026-05-02", zone)
    XCTAssertEqual(days.map(\.day), ["2026-04-29", "2026-04-30", "2026-05-01", "2026-05-02"])
    XCTAssertEqual(days[1].time, span(at(4, 30, 4), at(5, 1, 4)))
  }

  func test_noc_patri_dnu_ked_sa_clovek_zobudil() {
    let days = ShiftedDay.night.days("2026-05-01", "2026-05-02", zone)
    XCTAssertEqual(days.map(\.day), ["2026-05-01", "2026-05-02"])
    XCTAssertEqual(days[0].time, span(at(4, 30, 18), at(5, 1, 18)))
  }

  func test_dni_pri_zmene_casu_na_seba_nadvazuju() {
    for (from, to, hours) in [("2026-03-27", "2026-03-30", 23.0), ("2026-10-23", "2026-10-26", 25.0)] {
      for shift in [ShiftedDay.active, .night] {
        let days = shift.days(from, to, zone)
        XCTAssertEqual(days.count, 4)
        for (a, b) in zip(days, days.dropFirst()) { XCTAssertEqual(a.time.end, b.time.start) }
        XCTAssertEqual(days.filter { $0.time.duration == hours * 3600 }.count, 1)
      }
    }
  }

  func test_prekryty_spanok_z_telefonu_a_hodiniek_sa_rata_raz() {
    let phone = span(at(5, 3, 23), at(5, 4, 6))
    let watch = [span(at(5, 3, 23, 30), at(5, 4, 2)), span(at(5, 4, 2), at(5, 4, 6, 30))]
    XCTAssertEqual(Sleep.minutes(asleep: [phone] + watch, awake: [], in: night), 450)
  }

  func test_bdenie_sa_nerata_ani_ked_ho_druhy_zdroj_nevidel() {
    let phone = span(at(5, 3, 23), at(5, 4, 7))
    let up = [span(at(5, 4, 3), at(5, 4, 3, 20)), span(at(5, 4, 3, 10), at(5, 4, 3, 30))]
    XCTAssertEqual(Sleep.minutes(asleep: [phone], awake: up, in: night), 450)
  }

  func test_spanok_cez_hranicu_dna_sa_rozdeli_a_bez_spanku_nie_je_nic() {
    XCTAssertEqual(Sleep.minutes(asleep: [span(at(5, 4, 17), at(5, 4, 19))], awake: [], in: night), 60)
    XCTAssertNil(Sleep.minutes(asleep: [], awake: [span(at(5, 4, 1), at(5, 4, 2))], in: night))
  }
}
