import XCTest

/// Miesta, kde appka otvára niečo zo systému: pripomienky, diktovanie, čítačka, Fotky a zdieľanie.
final class SystemTest: AppCase {
  override func setUp() {
    super.setUp()
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
  }

  /// Pripomienka príde aj pri zavretej appke a ťuknutie na ňu otvorí Jedlo.
  func testPripomienkaUzavretiaDna() {
    remindToClose(expecting: "Je zapísané všetko, čo ste dnes jedli?")
    XCTAssertNotNil(find("Bielkoviny"))
    shot("63 po ťuknutí")
  }

  /// S nepotvrdeným jedlom príde v čase uzavretia dňa pripomienka naň.
  func testPripomienkaNepotvrdenehoJedla() {
    addEgg(confirmed: false)
    allow("Povoliť")
    remindToClose(expecting: "Do súčtu sa rátajú až po potvrdení")
    shot("69 nepotvrdené po ťuknutí")
    openUnconfirmed()
    tap("Potvrdiť jedlo")
  }

  /// Zapne uzavretie dňa o chvíľu, počká na pripomienku s textom [text] a ťukne na ňu.
  private func remindToClose(expecting text: String) {
    menu("Pripomienky")
    let close = app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", "Uzavretie dňa")).firstMatch
    if close.value as? String == "0" { close.tap() }
    allow("Povoliť")
    let at = Calendar.current.dateComponents([.hour, .minute], from: Date(timeIntervalSinceNow: 100))
    tap("Čas")
    tap("Prepnúť na textový režim vstupu")
    shot("60 čas")
    type("\(at.hour!)", into: 0, replacing: true)
    type("\(at.minute!)", into: 1, replacing: true)
    tap("Vybrať")
    shot("61 pripomienky")
    XCTAssertNil(find("Telefón má upozornenia z appky vypnuté", within: 1))
    tap("Späť")
    XCUIDevice.shared.press(.home)
    let banner = springboard.descendants(matching: .any)
      .matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    XCTAssertTrue(banner.waitForExistence(timeout: 130))
    shot("62 pripomienka")
    banner.tap()
  }

  func testDiktovanie() {
    tap("Pridať jedlo")
    tap("Diktovať")
    allow("Povoliť")
    allow("Povoliť")
    sleep(2)
    shot("64 diktovanie")
    // V simulátore rozpoznanie reči nie je, appka to má povedať a vrátiť sa k jedlu.
    let cancel = app.navigationBars.buttons.firstMatch
    if cancel.exists { cancel.tap() }
    XCTAssertNotNil(find("Čo ste jedli?"))
  }

  func testCiarovyKodBezFotoaparatu() {
    tap("Pridať jedlo")
    tap("Kód")
    allow("Povoliť")
    sleep(2)
    shot("65 čítačka")
    tap("Späť")
    XCTAssertNotNil(find("Čo ste jedli?"))
  }

  func testFotkaZGalerie() {
    tap("Pridať jedlo")
    tap("Galéria")
    sleep(4)
    shot("66 galéria")
    // Okno fotiek beží v inom procese, mriežka je pod vysvetlením o súkromí.
    app.coordinate(withNormalizedOffset: CGVector(dx: 0.16, dy: 0.47)).tap()
    app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.165)).tap()
    XCTAssertNotNil(find("Odobrať fotku"))
    shot("67 fotka pri jedle")
    tap("Odobrať fotku")
  }

  func testPoslaniePodkladov() {
    menu("Sledovanie pohybu")
    app.swipeUp()
    tap("Poslať podklady na kontrolu")
    sleep(3)
    shot("68 zdieľanie")
    XCTAssertTrue(app.otherElements["ActivityListView"].waitForExistence(timeout: 5))
  }
}

/// Odmietnutie upozornení. V simulátore sa už nedá vziať späť, Nastavenia tam Hlásenia nemajú, a pripomienky by potom
/// ostatným testom neprišli. Púšťa sa preto zvlášť na čerstvo nainštalovanej appke, s TEST_RUNNER_ASK=1.
final class AskTest: AppCase {
  func testOtazkaNaUpozornenia() throws {
    try XCTSkipUnless(ProcessInfo.processInfo.environment["ASK"] == "1", "púšťa sa zvlášť")
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    XCTAssertFalse(springboard.alerts.firstMatch.exists)
    addEgg(confirmed: false)
    let no = springboard.buttons["Nepovoliť"]
    XCTAssertTrue(no.waitForExistence(timeout: 8), "Otázka neprišla, test potrebuje čistú inštaláciu")
    shot("70 otázka na upozornenia")
    no.tap()

    for _ in 1...2 {
      openUnconfirmed()
      tap("Späť")
      XCTAssertFalse(springboard.alerts.firstMatch.waitForExistence(timeout: 3))
      XCTAssertEqual(app.state, .runningForeground)
    }

    let off = "Telefón má upozornenia z appky vypnuté"
    menu("Pripomienky")
    XCTAssertNotNil(find(off))
    shot("71 upozornenia vypnuté")
    let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
    settings.terminate()
    tap("Opraviť")
    XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 10))
    shot("72 nastavenia")
    app.activate()
    sleep(2)  // Ťuknutie počas prechodu medzi appkami sa stratí.
    XCTAssertNotNil(find(off))
    tap("Späť")
    openUnconfirmed()
    tap("Potvrdiť jedlo")
  }
}
