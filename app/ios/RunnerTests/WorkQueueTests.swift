import XCTest

@testable import Runner

/// Náprotivok WorkQueueTest.kt.
final class WorkQueueTests: XCTestCase {
  /// Odpovede drží, kým ich test nepustí.
  private final class Fake: Worker {
    let name: String
    let log: (String) -> Void
    var done: [(Bool) -> Void] = []
    var stopped: (() -> Void)?

    init(_ name: String, _ log: @escaping (String) -> Void) {
      self.name = name
      self.log = log
    }

    func work(_ job: String, _ done: @escaping (Bool) -> Void) {
      log("\(name) \(job)")
      self.done.append(done)
    }

    func stop(_ done: @escaping () -> Void) {
      log("\(name) stop")
      stopped = done
    }

    func destroy() { log("\(name) koniec") }
  }

  private var log: [String] = []
  private var timers: [() -> Void] = []
  private var hidden: [Fake] = []
  private lazy var queue = WorkQueue(
    hidden: { [unowned self] in
      hidden.append(fake("skryty\(hidden.count)"))
      return hidden.last!
    }, later: { [unowned self] in timers.append($0) })

  private func fake(_ name: String) -> Fake { Fake(name) { [unowned self] in log.append($0) } }
  private func add(_ name: String) {
    queue.add(.init(name: name) { [unowned self] in log.append("\(name) hotovo \($0)") })
  }
  private func logged(_ lines: String..., line: UInt = #line) {
    XCTAssertEqual(log, lines, line: line)
    log = []
  }

  func test_bez_obrazovky_ide_praca_po_jednej_a_system_dostane_odpoved_az_po_zavreti_dat() {
    add("meals")
    add("backup")
    logged("skryty0 meals")
    XCTAssertTrue(queue.has("backup"))
    hidden[0].done[0](true)
    logged("meals hotovo true", "skryty0 backup")
    hidden[0].done[1](false)
    logged("skryty0 stop")
    hidden[0].stopped!()
    logged("skryty0 koniec", "backup hotovo false")
    timers.forEach { $0() }
    logged()
  }

  func test_otvorena_appka_pracuje_sama_a_nezavrie_sa() {
    let screen = fake("obrazovka")
    queue.screenOn(screen)
    add("meals")
    screen.done[0](false)
    logged("obrazovka meals", "meals hotovo false")
    queue.whenFree { self.log.append("volno") }
    logged("volno")
  }

  func test_appka_otvorena_pocas_prace_pocka_na_zavretie_a_praca_sa_skusi_znova() {
    add("meals")
    add("backup")
    queue.screenOn(fake("obrazovka"))
    queue.whenFree { self.log.append("volno") }
    logged("skryty0 meals", "skryty0 stop")
    hidden[0].done[0](true)  // Oneskorená odpoveď už neplatí.
    logged()
    hidden[0].stopped!()
    logged("skryty0 koniec", "meals hotovo true", "volno", "obrazovka backup")
  }

  func test_zaseknuta_praca_otvoreniu_appky_nezabrani() {
    add("meals")
    queue.whenFree { self.log.append("volno") }
    XCTAssertEqual(timers.count, 1)
    timers[0]()
    logged("skryty0 meals", "skryty0 stop", "skryty0 koniec", "meals hotovo true", "volno")
    hidden[0].stopped!()
    logged()
    add("meals")
    logged("skryty1 meals")
  }

  func test_po_vyprsani_casu_dostane_system_odpoved_az_po_zavreti_a_nova_praca_pocka() {
    add("meals")
    queue.cancel("meals")
    add("backup")
    logged("skryty0 meals", "skryty0 stop")
    XCTAssertFalse(queue.has("meals"))
    hidden[0].stopped!()
    logged("skryty0 koniec", "meals hotovo true", "skryty1 backup")
  }

  func test_vyprsanie_casu_otvorenu_appku_nezavrie_a_cakajuca_praca_dostane_odpoved() {
    let screen = fake("obrazovka")
    queue.screenOn(screen)
    add("meals")
    add("backup")
    queue.cancel("backup")
    logged("obrazovka meals", "backup hotovo true")
    queue.cancel("meals")
    logged("meals hotovo true")
    screen.done[0](false)
    logged()
  }
}
