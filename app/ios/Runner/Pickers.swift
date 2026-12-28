import Flutter
import Photos
import SafariServices
import UIKit
import UniformTypeIdentifiers

/// Systémové okná nad appkou: výber súboru, priečinka a zdieľanie.
final class Pickers: NSObject, UIDocumentPickerDelegate {
  private var picked: ((URL?) -> Void)?

  static var top: UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    var top = scenes.flatMap(\.windows).first { $0.isKeyWindow }?.rootViewController
      ?? UIApplication.shared.delegate?.window??.rootViewController
    while let next = top?.presentedViewController, !next.isBeingDismissed { top = next }
    return top
  }

  /// Uloží kópiu súboru tam, kde si používateľ vyberie, `nil` = rozmyslel si to.
  func save(_ file: URL, _ done: @escaping (URL?) -> Void) {
    present(UIDocumentPickerViewController(forExporting: [file], asCopy: true), done)
  }

  /// Typ súboru ZIP hlásia rôzne úložiská inak, preto sa ponúkne všetko.
  func open(_ done: @escaping (URL?) -> Void) {
    present(UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true), done)
  }

  func folder(_ done: @escaping (URL?) -> Void) {
    present(UIDocumentPickerViewController(forOpeningContentTypes: [.folder]), done)
  }

  private func present(_ picker: UIDocumentPickerViewController, _ done: @escaping (URL?) -> Void) {
    picked?(nil)
    picked = done
    picker.delegate = self
    Self.top?.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    finish(urls.first)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { finish(nil) }

  private func finish(_ url: URL?) {
    picked?(url)
    picked = nil
  }

  static func send(_ file: URL) {
    top?.present(UIActivityViewController(activityItems: [file], applicationActivities: nil), animated: true)
  }

  /// Zavrie prehliadač otvorený nad appkou.
  static func closeBrowser() {
    if let browser = top as? SFSafariViewController { browser.dismiss(animated: true) }
  }

  /// Kópia fotky vo Fotkách. Do vlastného albumu by appka potrebovala prístup k celej knižnici.
  static func saveToLibrary(_ photo: URL, _ done: @escaping (Error?) -> Void) {
    PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
      guard status == .authorized else { return done(CocoaError(.fileWriteNoPermission)) }
      PHPhotoLibrary.shared().performChanges {
        PHAssetCreationRequest.forAsset().addResource(with: .photo, fileURL: photo, options: nil)
      } completionHandler: { ok, error in
        done(ok ? nil : error ?? CocoaError(.fileWriteUnknown))
      }
    }
  }
}
