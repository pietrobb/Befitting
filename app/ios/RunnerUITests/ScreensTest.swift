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
      "Moje údaje a ciele", "Komentátor", "Potraviny a recepty", "AI a kľúč", "Sledovanie pohybu", "Pripomienky", "Jazyk",
      "Dáta a zálohy", "O appke",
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

  /// Na malom displeji musí nad klávesnicou ostať vidno nájdenú potravinu aj tlačidlo na zapísanie.
  func testHladanieZjedeneho() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    addEgg()
    tap("Pridať jedlo")
    shot("36 pridať jedlo s históriou")
    type("vaj")
    let keyboard = app.keyboards.firstMatch
    XCTAssertTrue(keyboard.waitForExistence(timeout: 5))
    shot("37 hľadanie s klávesnicou")
    guard let egg = find("Vajce") else { return XCTFail("Vajce sa nenašlo") }
    XCTAssertTrue(egg.label.contains("Naposledy 110"), egg.label)
    XCTAssertLessThanOrEqual(egg.frame.maxY, keyboard.frame.minY)
    egg.tap()
    guard let add = find("Pridať ·") else { return XCTFail("Chýba tlačidlo Pridať") }
    shot("38 vybraté s klávesnicou")
    XCTAssertLessThanOrEqual(add.frame.maxY, keyboard.frame.minY)
    XCTAssertLessThanOrEqual(egg.frame.maxY, add.frame.minY)
    add.tap()
    XCTAssertNotNil(find("Potvrdiť jedlo"))
    shot("39 zapísané z histórie")
    tap("Potvrdiť jedlo")
  }

  func testPoznamkaKuDnu() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    tap("Jedlo")
    // Pri viacerých jedlách je karta na konci dňa, jej okraj pod spodnou lištou nestačí.
    guard let bar = find("Štatistiky") else { return XCTFail("Chýba spodná lišta") }
    for _ in 0..<5 {
      if let e = find("Poznámka ku dňu", within: 1), e.frame.maxY < bar.frame.minY { break }
      app.swipeUp()
    }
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
