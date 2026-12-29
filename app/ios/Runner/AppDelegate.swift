import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var bridge: Bridge?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    Tracker.shared.launched(byLocation: launchOptions?[.location] != nil)
    Background.register()
    // Keď appku na pozadí zobudila poloha alebo naplánovaná práca, obrazovky netreba.
    // Šetrí to batériu aj čas, ktorý systém dá.
    if application.applicationState != .background { showApp() }
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func applicationWillEnterForeground(_ application: UIApplication) {
    super.applicationWillEnterForeground(application)
    showApp()
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
    Diag.log("app_open")
    Tracker.shared.arm()
    Reminders.refresh()  // Povolenie mohlo pribudnúť v Nastaveniach.
  }

  /// Widget otvára befitting://meal, befitting://goOut, befitting://food a befitting://favorite/id.
  override func application(
    _ app: UIApplication, open url: URL, options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    guard let what = Launch.what(url) else {
      return super.application(app, open: url, options: options)
    }
    Launch.opened(by: what)
    return true
  }

  private func showApp() {
    guard window == nil else { return }
    let page = FlutterViewController()
    page.loadDefaultSplashScreenView()
    window = UIWindow(frame: UIScreen.main.bounds)
    window?.rootViewController = page
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = registrar(forPlugin: "Befitting") { bridge = Bridge(messenger: registrar.messenger()) }
    window?.makeKeyAndVisible()
  }

  /// Pripomienka sa ukáže, aj keď je appka práve otvorená.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter, willPresent notification: UNNotification,
    withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    done([.banner, .list, .sound])
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
    withCompletionHandler done: @escaping () -> Void
  ) {
    if let what = Launch.what(reminder: response.notification.request.identifier) { Launch.opened(by: what) }
    done()
  }
}
