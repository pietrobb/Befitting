import CoreLocation
import XCTest

/// Vymyslená prechádzka v parku, bez skutočnej polohy. Simulátor nemá krokomer ani barometer.
final class WalkTest: AppCase {
  private let start = CLLocationCoordinate2D(latitude: 40.7712, longitude: -73.9742)
  private var meters = 0.0

  /// Každú sekundu posun o 1,5 m na severovýchod.
  private func walk(_ seconds: Int) {
    for _ in 0..<seconds {
      meters += 1.5
      let d = meters / 111_195 / 2.squareRoot()
      XCUIDevice.shared.location = XCUILocation(
        location: CLLocation(
          coordinate: .init(latitude: start.latitude + d, longitude: start.longitude + d / cos(start.latitude * .pi / 180)),
          altitude: 20, horizontalAccuracy: 5, verticalAccuracy: 5, course: 45, speed: 1.5, timestamp: Date()))
      Thread.sleep(forTimeInterval: 1)
    }
  }

  /// Verejná funkcia na zamknutie v XCTest nie je.
  private func lock() {
    let press = NSSelectorFromString("pressLockButton")
    guard XCUIDevice.shared.responds(to: press) else { return XCTFail("Telefón sa nedá zamknúť") }
    XCUIDevice.shared.perform(press)
    Thread.sleep(forTimeInterval: 1)
  }

  func testIdemVonAjSoZamknutymTelefonom() {
    app.resetAuthorizationStatus(for: .location)
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    if find("Ukončiť zaznamenávanie", within: 2) != nil { tap("Ukončiť zaznamenávanie") }
    walk(2)
    tap("Idem von")
    shot("50 čím sa ide")
    tap("Pešo")
    allow("Povoliť len pri používaní apky")
    XCTAssertNotNil(find("Zaznamenávam trasu"))
    shot("51 záznam")
    walk(20)
    XCUIDevice.shared.press(.home)
    walk(5)
    shot("52 na pozadí")
    walk(25)
    lock()
    walk(30)
    lock()
    app.activate()
    XCTAssertNotNil(find("Zaznamenávam trasu"))
    walk(5)
    shot("53 po odomknutí")
    tap("Ukončiť")
    shot("54 uložená trasa")
    tap("Mapa a podrobnosti")
    Thread.sleep(forTimeInterval: 8)
    shot("55 mapa")
  }

  func testZaznamPokracujePoUkonceniAppky() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    if find("Ukončiť zaznamenávanie", within: 2) != nil { tap("Ukončiť zaznamenávanie") }
    walk(2)
    tap("Idem von")
    tap("Pešo")
    allow("Povoliť len pri používaní apky")
    XCTAssertNotNil(find("Zaznamenávam trasu"))
    walk(20)
    app.terminate()
    launch()
    XCTAssertNotNil(find("Zaznamenávam trasu"))
    walk(10)
    shot("56 záznam po ukončení appky")
    tap("Ukončiť")
    XCTAssertNil(find("Zaznamenávam trasu", within: 2))
  }
}
