import XCTest

final class WidgetTest: AppCase {
  func testOdkazyWidgetu() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    XCUIDevice.shared.press(.home)
    app.open(URL(string: "befitting://meal")!)
    XCTAssertNotNil(find("Čo ste jedli?"))
    tap("Späť")
    XCUIDevice.shared.press(.home)
    app.open(URL(string: "befitting://goOut")!)
    XCTAssertNotNil(find("Ako idete?"))
    app.terminate()
    app.open(URL(string: "befitting://meal")!)
    XCTAssertNotNil(find("What did you eat?") ?? find("Čo ste jedli?"))
  }

  func testWidgetNaPloche() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    addEgg()
    tap("Vajce")
    tap("Pridať medzi obľúbené")
    tap("Uložiť")
    tap("Späť")
    XCUIDevice.shared.press(.home)
    sleep(2)
    springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.62)).press(forDuration: 2.5)
    sleep(2)
    springboard.buttons["Upraviť"].tap()
    sleep(1)
    springboard.buttons["Pridať widget"].tap()
    sleep(3)
    let search = springboard.searchFields.firstMatch
    XCTAssertTrue(search.waitForExistence(timeout: 5))
    search.tap()
    search.typeText("Befitting")
    sleep(2)
    springboard.cells["Befitting"].firstMatch.tap()
    sleep(3)
    shot("70 malý widget")
    springboard.swipeLeft()
    sleep(1)
    shot("71 stredný widget")
    springboard.swipeLeft()
    sleep(1)
    shot("73 veľký widget")
    springboard.buttons.matching(NSPredicate(format: "label ENDSWITH %@", "Pridať widget")).firstMatch.tap()
    sleep(2)
    springboard.buttons["Hotovo"].firstMatch.tap()
    sleep(3)
    shot("72 widget na ploche")
    XCTAssertTrue(springboard.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", "kcal")).firstMatch.exists)
    springboard.buttons["Idem von"].firstMatch.tap()
    XCTAssertNotNil(find("Ako idete?") ?? find("How are you going?"))
    XCUIDevice.shared.press(.home)
    sleep(2)
    springboard.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Vajce")).firstMatch.tap()
    XCTAssertNotNil(find("Zapísané: Vajce"))
    shot("74 zapísané z widgetu")
  }
}
