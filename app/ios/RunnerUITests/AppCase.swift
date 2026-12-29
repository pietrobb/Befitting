import XCTest

/// Ovládanie appky podľa popisov, ktoré číta aj VoiceOver, a snímky do výsledku testu.
class AppCase: XCTestCase {
  let app = XCUIApplication()
  let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

  override func setUp() {
    continueAfterFailure = false
    executionTimeAllowance = 300
  }

  override func tearDown() {
    if (testRun?.failureCount ?? 0) > 0 { shot("zlyhalo \(name)") }
  }

  func launch() {
    app.launchArguments = ["-AppleLanguages", "(sk)", "-AppleLocale", "sk_SK"]
    app.launch()
    XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
  }

  func shot(_ name: String) {
    Thread.sleep(forTimeInterval: 1)
    let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    a.name = name
    a.lifetime = .keepAlways
    add(a)
  }

  /// Posledný viditeľný prvok, ktorého popis sa začína textom [label].
  func find(_ label: String, within seconds: TimeInterval = 10) -> XCUIElement? {
    let all = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", label))
    let end = Date(timeIntervalSinceNow: seconds)
    repeat {
      if let e = all.allElementsBoundByIndex.last(where: { $0.isHittable }) { return e }
      Thread.sleep(forTimeInterval: 0.3)
    } while Date() < end
    return nil
  }

  func tap(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
    guard let e = find(label) else {
      shot("chyba \(label)")
      XCTFail("Na obrazovke nie je „\(label)“", file: file, line: line)
      return
    }
    e.tap()
    Thread.sleep(forTimeInterval: 0.8)
  }

  func type(_ text: String, into index: Int = 0, replacing: Bool = false) {
    // Bežné pole, heslo a viacriadkový text.
    let kinds: [XCUIElement.ElementType] = [.textField, .secureTextField, .textView]
    let any = NSPredicate(format: "elementType IN %@", kinds.map { NSNumber(value: $0.rawValue) })
    let field = app.descendants(matching: .any).matching(any).element(boundBy: index)
    XCTAssertTrue(field.waitForExistence(timeout: 5))
    field.tap()
    if replacing { field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 3)) }
    field.typeText(text)
  }

  func menu(_ item: String) {
    tap("Menu")
    tap(item)
  }

  /// Odpovie na systémovú otázku, ak príde.
  func allow(_ button: String, within seconds: TimeInterval = 5) {
    let b = springboard.buttons[button]
    if b.waitForExistence(timeout: seconds) { b.tap() }
  }

  func addEgg(confirmed: Bool = true) {
    tap("Pridať jedlo")
    tap("Ručne")
    type("vajce")
    shot("30 hľadanie")
    tap("Vajce")
    shot("31 množstvo")
    type("110")
    tap("Uložiť")
    shot("32 potvrdenie")
    tap(confirmed ? "Potvrdiť jedlo" : "Späť")
  }

  /// V dni môžu byť aj potvrdené vajcia z iných testov a nepotvrdené pod nimi.
  func openUnconfirmed() {
    app.swipeUp()
    let all = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "treba potvrdiť"))
    XCTAssertTrue(all.firstMatch.waitForExistence(timeout: 5))
    all.allElementsBoundByIndex.last?.tap()
  }
}
