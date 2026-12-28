import AVFoundation
import Speech
import UIKit

/// Rozpoznanie reči. Android na to má hotové okno systému, na iPhone ho appka kreslí sama.
final class Dictation: UIViewController {
  enum Failure: Error { case unavailable }

  /// Po takomto tichu sa diktovanie ukončí samo, ako v Androide.
  private static let silence: TimeInterval = 3

  private let recognizer: SFSpeechRecognizer
  private let engine = AVAudioEngine()
  private let request = SFSpeechAudioBufferRecognitionRequest()
  private var task: SFSpeechRecognitionTask?
  private var quiet: Timer?
  private var done: ((Result<String?, Error>) -> Void)?
  private let said = UILabel()

  /// Vypýta si povolenia a otvorí okno. Vráti text, `nil` = používateľ ho zavrel.
  static func open(language: String, _ done: @escaping (Result<String?, Error>) -> Void) {
    guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: language)), recognizer.isAvailable else {
      return done(.failure(Failure.unavailable))
    }
    SFSpeechRecognizer.requestAuthorization { speech in
      AVAudioSession.sharedInstance().requestRecordPermission { microphone in
        DispatchQueue.main.async {
          guard speech == .authorized, microphone, let top = Pickers.top else {
            return done(.failure(Failure.unavailable))
          }
          let page = Dictation(recognizer)
          do { try page.listen() } catch { return done(.failure(error)) }
          page.done = done
          let frame = UINavigationController(rootViewController: page)
          frame.isModalInPresentation = true
          frame.sheetPresentationController?.detents = [.medium()]
          top.present(frame, animated: true)
        }
      }
    }
  }

  private init(_ recognizer: SFSpeechRecognizer) {
    self.recognizer = recognizer
    super.init(nibName: nil, bundle: nil)
  }

  required init?(coder: NSCoder) { nil }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .systemBackground
    navigationItem.leftBarButtonItem = UIBarButtonItem(
      systemItem: .cancel, primaryAction: UIAction { [unowned self] _ in close(nil) })
    navigationItem.rightBarButtonItem = UIBarButtonItem(
      systemItem: .done, primaryAction: UIAction { [unowned self] _ in close(said.text) })
    let microphone = UIImageView(
      image: UIImage(systemName: "mic.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 44)))
    microphone.tintColor = .label
    microphone.contentMode = .scaleAspectFit
    said.font = .preferredFont(forTextStyle: .title2)
    said.adjustsFontForContentSizeCategory = true
    said.numberOfLines = 0
    said.textAlignment = .center
    let stack = UIStackView(arrangedSubviews: [microphone, said])
    stack.axis = .vertical
    stack.spacing = 20
    stack.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(stack)
    let area = view.safeAreaLayoutGuide
    NSLayoutConstraint.activate([
      stack.topAnchor.constraint(equalTo: area.topAnchor, constant: 24),
      stack.leadingAnchor.constraint(equalTo: area.leadingAnchor, constant: 24),
      stack.trailingAnchor.constraint(equalTo: area.trailingAnchor, constant: -24),
    ])
  }

  private func listen() throws {
    let session = AVAudioSession.sharedInstance()
    try session.setCategory(.record, mode: .measurement, options: .duckOthers)
    try session.setActive(true, options: .notifyOthersOnDeactivation)
    let input = engine.inputNode
    let format = input.outputFormat(forBus: 0)
    guard format.sampleRate > 0, format.channelCount > 0 else { throw Failure.unavailable }
    // Kde to jazyk dovolí, zvuk neopustí telefón.
    request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition
    request.shouldReportPartialResults = true
    input.installTap(onBus: 0, bufferSize: 1024, format: format) { [request] buffer, _ in request.append(buffer) }
    engine.prepare()
    try engine.start()
    task = recognizer.recognitionTask(with: request) { [weak self] result, error in
      DispatchQueue.main.async { self?.heard(result, error) }
    }
  }

  private func heard(_ result: SFSpeechRecognitionResult?, _ error: Error?) {
    if let result {
      said.text = result.bestTranscription.formattedString
      quiet?.invalidate()
      quiet = .scheduledTimer(withTimeInterval: Self.silence, repeats: false) { [weak self] _ in
        self?.close(self?.said.text)
      }
      if result.isFinal { close(said.text) }
    } else if let error = error as NSError? {
      // Ticho nie je chyba. Bez textu ide najčastejšie o vypnuté diktovanie v Nastaveniach telefónu.
      let silent = error.domain == "kAFAssistantErrorDomain" && error.code == 1110
      close(said.text, said.text == nil && !silent ? error : nil)
    }
  }

  private func close(_ text: String?, _ error: Error? = nil) {
    guard let done else { return }
    self.done = nil
    quiet?.invalidate()
    engine.stop()
    engine.inputNode.removeTap(onBus: 0)
    request.endAudio()
    task?.cancel()
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    let answer: Result<String?, Error> = error.map { .failure($0) } ?? .success(text?.isEmpty == false ? text : nil)
    guard presentingViewController != nil else { return done(answer) }
    dismiss(animated: true) { done(answer) }
  }
}
