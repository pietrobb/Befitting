import XCTest

final class ScreensTest: AppCase {
  func testHlavneObrazovky() {
    launch()
    if find("Zadať váhu", within: 6) != nil {
      tap("Zadať váhu")
      type("82,5")
      tap("Uložiť")
      shot("01 váha")
      tap("Zapísať")
    }
    XCTAssertNotNil(find("Idem von"))
    shot("02 pohyb")
    tap("Jedlo")
    shot("03 jedlo")
    tap("Pridať jedlo")
    shot("04 pridať jedlo")
    tap("Späť")
    tap("Štatistiky")
    shot("05 štatistiky")
    for (n, page) in [
      "Moje údaje a ciele", "Potraviny a recepty", "AI a kľúč", "Sledovanie pohybu", "Pripomienky", "Jazyk",
      "Dáta a zálohy",
    ].enumerated() {
      menu(page)
      shot("\(n + 10) \(page)")
      tap("Späť")
    }
  }

  func testMapa() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    tap("Mapa a podrobnosti")
    Thread.sleep(forTimeInterval: 8)
    shot("20 mapa")
    app.swipeUp()
    shot("21 podrobnosti")
  }

  func testRucneJedlo() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    tap("Pridať jedlo")
    tap("Ručne")
    tap("Pridať")
    type("vajce")
    shot("30 hľadanie")
    tap("Vajce")
    shot("31 množstvo")
    type("110")
    tap("Uložiť")
    shot("32 potvrdenie")
    tap("Potvrdiť jedlo")
    shot("33 jedlo zapísané")
  }
}
