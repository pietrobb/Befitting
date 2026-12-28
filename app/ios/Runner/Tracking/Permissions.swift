import CoreLocation
import UIKit
import UserNotifications

/// Povolenia, ktoré sledovanie potrebuje, a otázky na ne.
final class Permissions: NSObject {
  private static let askedAlways = "askedAlways"

  private let locations = CLLocationManager()
  private let pedometer = Pedometer()

  /// Bez presnej polohy by trasa skákala po stovkách metrov.
  var location: Bool { someLocation && locations.accuracyAuthorization == .fullAccuracy }
  var background: Bool { locations.authorizationStatus == .authorizedAlways }
  var activity: Bool { Pedometer.status == .authorized }

  private var someLocation: Bool {
    [.authorizedAlways, .authorizedWhenInUse].contains(locations.authorizationStatus)
  }

  /// Opýta sa. Na čo sa už systém raz pýtal, sa druhý raz nespýta, vtedy pomôžu len Nastavenia.
  func fix(_ what: String) {
    switch what {
    case "location" where locations.authorizationStatus == .notDetermined:
      locations.requestWhenInUseAuthorization()
    case "background" where !UserDefaults.standard.bool(forKey: Self.askedAlways) && someLocation:
      UserDefaults.standard.set(true, forKey: Self.askedAlways)
      locations.requestAlwaysAuthorization()
    case "activity" where Pedometer.status == .notDetermined:
      pedometer.count(from: Date(timeIntervalSinceNow: -60), to: Date()) { _ in }
    case "notifications":
      askNotifications()
    default:
      openSettings()
    }
  }

  private func askNotifications() {
    let center = UNUserNotificationCenter.current()
    center.getNotificationSettings { s in
      if s.authorizationStatus == .notDetermined {
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
          if granted { DispatchQueue.main.async { Reminders.refresh() } }
        }
      } else {
        DispatchQueue.main.async { self.openSettings() }
      }
    }
  }

  private func openSettings() {
    UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)
  }
}
