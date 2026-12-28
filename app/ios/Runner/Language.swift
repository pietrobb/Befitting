import Foundation

/// Jazyk zvolený v appke. Upozornenia a widget sa kreslia aj vtedy, keď appka nebeží.
enum Language {
  private static let key = "language"

  static func save(_ code: String) { UserDefaults.standard.set(code, forKey: key) }

  static var code: String {
    UserDefaults.standard.string(forKey: key)
      ?? Bundle.main.preferredLocalizations.first ?? "en"
  }

  static func text(_ key: String, _ values: CVarArg...) -> String {
    let found = bundle(code).localizedString(forKey: key, value: nil, table: nil)
    return values.isEmpty ? found : String(format: found, arguments: values)
  }

  private static func bundle(_ code: String) -> Bundle {
    for name in [code == "zh" ? "zh-Hans" : code, "en"] {
      if let path = Bundle.main.path(forResource: name, ofType: "lproj"), let b = Bundle(path: path) {
        return b
      }
    }
    return .main
  }
}
