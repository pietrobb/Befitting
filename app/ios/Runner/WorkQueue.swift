import Foundation

/// Kto prácu robí: Dart otvorenej appky, alebo vlastný Dart bez obrazovky.
protocol Worker: AnyObject {
  /// [done] dostane, či to treba skúsiť znova.
  func work(_ job: String, _ done: @escaping (Bool) -> Void)

  /// Zahodí rozrobené a zavrie dáta.
  func stop(_ done: @escaping () -> Void)
  func destroy()
}

/// Náprotivok WorkQueue.kt. Práca ide po jednej a dáta má otvorené vždy len jeden Dart. Otvorená appka si prácu
/// spraví sama, inak vznikne [hidden] a po poslednej práci zanikne. Keby sa nevedel zavrieť, [later] ho po čase
/// ukončí. Všetko beží na hlavnom vlákne.
final class WorkQueue {
  struct Job {
    let name: String
    let finished: (_ again: Bool) -> Void
  }

  private let hidden: () -> Worker
  private let later: (@escaping () -> Void) -> Void
  private var waiting: [Job] = []
  private var current: (id: Int, job: Job)?
  private var started = 0
  private var screen: Worker?
  private var own: Worker?
  private var closing = false
  private var afterClose: [() -> Void] = []

  init(hidden: @escaping () -> Worker, later: @escaping (@escaping () -> Void) -> Void) {
    self.hidden = hidden
    self.later = later
  }

  func has(_ name: String) -> Bool { current?.job.name == name || waiting.contains { $0.name == name } }

  func add(_ job: Job) {
    waiting.append(job)
    next()
  }

  /// Systému došiel čas. Na rozdiel od Androidu čaká na odpoveď aj teraz, dostane ju po zavretí dát.
  func cancel(_ name: String) {
    let dropped = waiting.filter { $0.name == name }
    waiting.removeAll { $0.name == name }
    dropped.forEach { $0.finished(true) }
    guard let job = current?.job, job.name == name else { return }
    current = nil
    if own != nil { return close { job.finished(true) } }
    job.finished(true)
    next()
  }

  /// Obrazovka na iPhone žije až do konca appky.
  func screenOn(_ worker: Worker) { screen = worker }

  /// Appka chce otvoriť dáta, práca bez obrazovky jej musí uvoľniť miesto.
  func whenFree(_ then: @escaping () -> Void) {
    if own == nil { return then() }
    let job = current?.job
    current = nil
    close {
      job?.finished(true)
      then()
    }
  }

  private func next() {
    if current != nil || closing || waiting.isEmpty { return }
    let job = waiting.removeFirst()
    started += 1
    let id = started
    current = (id, job)
    let worker = own ?? screen ?? hidden()
    if worker !== screen { own = worker }
    worker.work(job.name) { [weak self] again in
      if self?.current?.id == id { self?.end(again) }
    }
  }

  private func end(_ again: Bool) {
    guard let job = current?.job else { return }
    current = nil
    // Kým systém nedostane odpoveď, nechá appku bežať. Dostane ju, až keď sú dáta zavreté.
    if own != nil && waiting.isEmpty { return close { job.finished(again) } }
    job.finished(again)
    next()
  }

  private func close(_ then: @escaping () -> Void) {
    afterClose.append(then)
    guard !closing, let worker = own else { return }
    closing = true
    var closed = false
    let end = { [self] in
      if closed { return }
      closed = true
      worker.destroy()
      own = nil
      closing = false
      let all = afterClose
      afterClose = []
      all.forEach { $0() }
      next()
    }
    later(end)
    worker.stop(end)
  }
}
