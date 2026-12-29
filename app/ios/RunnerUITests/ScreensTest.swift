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

  func testRucneJedlo() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    addEgg()
    shot("33 jedlo zapísané")
  }

  func testPoznamkaKuDnu() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    tap("Jedlo")
    if find("Poznámka ku dňu", within: 2) == nil { app.swipeUp() }
    tap("Poznámka ku dňu")
    tap("dobre")
    type("Dlhá prechádzka po daždi")
    XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5))
    shot("34 poznámka s klávesnicou")
    tap("Uložiť")
    XCTAssertNotNil(find("Nálada: dobre"))
    shot("35 poznámka zapísaná")
  }
}
