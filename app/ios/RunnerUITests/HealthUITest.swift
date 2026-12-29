import XCTest

final class HealthUITest: AppCase {
  func testZdravieSaZapneAzSoSuhlasom() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    menu("Zdravie")
    XCTAssertNil(find("Otvoriť Zdravie", within: 1))
    shot("80 zdravie vypnuté")
    app.switches.firstMatch.tap()
    // Otázku systém ukáže len raz za inštaláciu.
    let all = app.staticTexts["Zapnúť všetky"]
    if all.waitForExistence(timeout: 8) {
      shot("81 otázka na zdravie")
      all.tap()
      app.buttons["Povoliť"].tap()
    }
    XCTAssertNotNil(find("Otvoriť Zdravie"))
    shot("82 zdravie zapnuté")
    tap("Otvoriť Zdravie")
    let health = XCUIApplication(bundleIdentifier: "com.apple.Health")
    XCTAssertTrue(health.wait(for: .runningForeground, timeout: 10))
    shot("83 appka zdravie")
    app.activate()
    sleep(2)
    app.switches.firstMatch.tap()
    // Spýta sa, len keď v Zdraví niečo bolo.
    if find("Ponechať", within: 3) != nil { tap("Ponechať") }
    XCTAssertNotNil(find("Preberať údaje"))
    XCTAssertNil(find("Otvoriť Zdravie", within: 1))
  }
}
