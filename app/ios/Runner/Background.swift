import BackgroundTasks
import Flutter

/// Jedlá čakajúce na AI a týždenná záloha aj bez otvorenej appky, náprotivok Background.kt. Kedy, povie Dart cez
/// [plan], spustí to systém. Presný čas iOS nezaručuje, preto to isté robí aj appka po otvorení.
enum Background {
  enum Job: String, CaseIterable {
    case meals, backup

    /// Rovnaké mená musia byť v Info.plist.
    var id: String { "io.github.pietrobb.befitting.\(rawValue)" }

    /// Najskôr za aký čas sa skúsi znova, čo sa nepodarilo.
    var pause: TimeInterval { self == .meals ? 15 * 60 : 60 * 60 }
    var pauseKey: String { "work.\(rawValue).pause" }
  }

  private static let closeTime: TimeInterval = 10

  /// Po vypršaní času systém appku, ktorá neodpovie, ukončí aj s bežiacim záznamom trasy.
  private static let expiredTime: TimeInterval = 3

  private static let waitingKey = "work.waiting"
  private static let backupKey = "work.backupAt"

  static let queue = WorkQueue(
    hidden: hidden, later: { DispatchQueue.main.asyncAfter(deadline: .now() + closeTime, execute: $0) })

  /// Systém to dovolí len počas štartu appky.
  static func register() {
    for job in Job.allCases {
      BGTaskScheduler.shared.register(forTaskWithIdentifier: job.id, using: .main) { start(job, $0) }
    }
  }

  static func plan(waiting: Int, backupAt: Date?) {
    UserDefaults.standard.set(waiting, forKey: waitingKey)
    UserDefaults.standard.set(backupAt?.timeIntervalSince1970, forKey: backupKey)
    plan()
  }

  /// Kedy najskôr ktorú prácu spustiť, čo v odpovedi nie je, spúšťať netreba.
  static func due(waiting: Int, backupAt: Date?, paused: [Job: Date]) -> [Job: Date] {
    var due: [Job: Date] = [:]
    if waiting > 0 { due[.meals] = paused[.meals] ?? Date(timeIntervalSince1970: 0) }
    if let backupAt { due[.backup] = max(backupAt, paused[.backup] ?? backupAt) }
    return due
  }

  private static func date(_ key: String) -> Date? {
    (UserDefaults.standard.object(forKey: key) as? Double).map(Date.init(timeIntervalSince1970:))
  }

  private static func plan(_ done: @escaping () -> Void = {}) {
    BGTaskScheduler.shared.getPendingTaskRequests { pending in
      DispatchQueue.main.async {
        let due = Background.due(
          waiting: UserDefaults.standard.integer(forKey: waitingKey), backupAt: date(backupKey),
          paused: Job.allCases.reduce(into: [:]) { $0[$1] = date($1.pauseKey) })
        // Bežiaca práca sa preplánuje po skončení.
        for job in Job.allCases where !queue.has(job.rawValue) {
          let planned = pending.first { $0.identifier == job.id }
          guard let at = due[job] else {
            if planned != nil { BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: job.id) }
            continue
          }
          if let old = planned?.earliestBeginDate, abs(old.timeIntervalSince(at)) < 1 { continue }
          submit(job, at)
        }
        done()
      }
    }
  }

  private static var refused: String?

  private static func submit(_ job: Job, _ at: Date) {
    let request = BGProcessingTaskRequest(identifier: job.id)
    request.requiresNetworkConnectivity = job == .meals
    request.earliestBeginDate = at
    do {
      try BGTaskScheduler.shared.submit(request)
      refused = nil
    } catch {
      // V simulátore vždy, v telefóne pri vypnutej aktualizácii na pozadí. Do denníka stačí raz.
      let why = "\((error as NSError).code)"
      if refused != why { Diag.log("work_refused", why) }
      refused = why
    }
  }

  private static func start(_ job: Job, _ task: BGTask) {
    Diag.log("work", job.rawValue)
    var answered = false
    let finish = { (again: Bool) in
      if answered { return }
      answered = true
      Diag.log("work_end", "\(job.rawValue) \(again)")
      UserDefaults.standard.set(Date().timeIntervalSince1970 + job.pause, forKey: job.pauseKey)
      // Po odpovedi systém appku hneď uspí, plán musí byť hotový predtým.
      plan { task.setTaskCompleted(success: !again) }
    }
    task.expirationHandler = {
      DispatchQueue.main.async {
        queue.cancel(job.rawValue)
        DispatchQueue.main.asyncAfter(deadline: .now() + expiredTime) { finish(true) }
      }
    }
    queue.add(.init(name: job.rawValue, finished: finish))
  }

  /// Dart bez obrazovky, začína funkciou `background` v main.dart.
  static func hidden() -> Worker {
    let engine = FlutterEngine(name: "background", project: nil, allowHeadlessExecution: true)
    engine.run(withEntrypoint: "background")
    GeneratedPluginRegistrant.register(with: engine)
    let channel = FlutterMethodChannel(name: "befitting/tracking", binaryMessenger: engine.binaryMessenger)
    let permissions = Permissions()
    channel.setMethodCallHandler { call, result in
      if !Calls.withoutScreen(call, permissions, result) { result(FlutterMethodNotImplemented) }
    }
    return DartWorker(channel, engine)
  }
}

/// Prvá správa počká v kanáli, kým sa jej Dart začne venovať.
final class DartWorker: Worker {
  private let channel: FlutterMethodChannel
  private let engine: FlutterEngine?

  init(_ channel: FlutterMethodChannel, _ engine: FlutterEngine? = nil) {
    self.channel = channel
    self.engine = engine
  }

  func work(_ job: String, _ done: @escaping (Bool) -> Void) {
    channel.invokeMethod("work", arguments: job) { done($0 as? Bool != false) }
  }

  func stop(_ done: @escaping () -> Void) { channel.invokeMethod("stop", arguments: nil) { _ in done() } }

  func destroy() {
    channel.setMethodCallHandler(nil)
    engine?.destroyContext()
  }
}
