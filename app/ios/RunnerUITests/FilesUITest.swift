import XCTest

/// Záloha odíde do systémovej appky Súbory, dáta sa zmažú a zo zálohy sa vrátia (T13).
final class FilesUITest: AppCase {
  func testZalohaZmazanieAObnova() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    addEgg()
    menu("Dáta a zálohy")
    let before = counts()
    XCTAssertFalse(before.contains("Jedlá 0"), before)

    tap("Vytvoriť úplnú zálohu")
    type("tajne")
    tap("Pokračovať")
    tap("Uložiť")
    tapInFiles("Uložiť")
    if find("Nahradiť", within: 2) != nil { tap("Nahradiť") }
    let saved = find("Uložené: befitting-zaloha")?.label ?? ""
    // Súbory môžu príponu skrývať, preto sa hľadá názov bez nej.
    guard let name = saved.firstMatch(of: "befitting-zaloha-[0-9]{4}-[0-9]{2}-[0-9]{2}-[0-9]{4}") else {
      return XCTFail("V hlásení nie je názov zálohy: „\(saved)“")
    }
    shot("40 záloha uložená")

    app.swipeUp()
    tap("Zmazať všetky dáta")
    tap("Pokračovať")
    tap("Zmazať všetko")
    XCTAssertNotNil(find("Appka je prázdna."))
    app.swipeDown()
    XCTAssertTrue(counts().hasPrefix("Jedlá 0, fotky 0, trasy a pohyb 0, merania 0"), counts())
    shot("41 zmazané")

    tap("Obnoviť zo zálohy")
    tapInFiles(name)
    type("zle")
    tap("Otvoriť")
    XCTAssertNotNil(find("Heslo nesedí"))
    type("tajne")
    tap("Otvoriť")
    tap("Obnoviť")
    XCTAssertNotNil(find("Záloha je obnovená."))
    shot("42 obnovené")
    XCTAssertEqual(records(counts()), records(before))
  }

  /// Heslo ide do Keychain a odtiaľ sa pri zálohe prečíta.
  func testTyzdennaZaloha() {
    launch()
    if find("Dnes nie", within: 6) != nil { tap("Dnes nie") }
    menu("Dáta a zálohy")
    let weekly = app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", "Automaticky každý týždeň")).firstMatch
    if weekly.value as? String == "1" {
      weekly.tap()
      tap("Vypnúť")
    }
    weekly.tap()
    type("tajne")
    tap("Vybrať priečinok")
    // Prvé otvorenie ukáže „Posledné“, kde žiadny priečinok nie je.
    if app.tabBars.buttons["Prechádzať"].waitForExistence(timeout: 5) { app.tabBars.buttons["Prechádzať"].tap() }
    let phone = app.cells.matching(NSPredicate(format: "label BEGINSWITH %@", "Na mojom iPhone")).firstMatch
    if phone.waitForExistence(timeout: 3) { phone.tap() }
    tapInFiles("Otvoriť")
    XCTAssertNotNil(find("Prvá záloha je v priečinku"))
    shot("43 týždenná záloha")
    weekly.tap()
    tap("Vypnúť")
  }

  private func counts() -> String { find("Jedlá ")?.label ?? "" }

  /// Bez veľkosti, tá sa po obnove môže líšiť.
  private func records(_ counts: String) -> String { counts.components(separatedBy: " Spolu")[0] }

  /// Okno Súbory sa kreslí v inom procese a chvíľu sa otvára.
  private func tapInFiles(_ label: String) {
    let files = app.navigationBars["FullDocumentManagerViewControllerNavigationBar"]
    XCTAssertTrue(files.waitForExistence(timeout: 15))
    sleep(2)
    let file = app.cells.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
    let button = files.buttons[label]
    // Zoznam načíta len riadky na obrazovke, novšia záloha môže byť nižšie.
    for _ in 0..<5 where !file.exists && !button.exists {
      app.swipeUp()
      sleep(2) // Ťuknutie do zoznamu v pohybe ho len zastaví.
    }
    (file.exists ? file : button).tap()
    Thread.sleep(forTimeInterval: 1)
  }
}

private extension String {
  func firstMatch(of pattern: String) -> String? {
    range(of: pattern, options: .regularExpression).map { String(self[$0]) }
  }
}
