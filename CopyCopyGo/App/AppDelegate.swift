import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings: Settings
    private let store: TranslationStore
    private var statusBar: StatusBarController?
    private var clipboardWatcher: ClipboardWatcher?

    override init() {
        settings = Settings()
        store = TranslationStore(settings: settings)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let popoverView = PopoverView(store: store, settings: settings) { [weak self] in
            self?.translateScreenSelection()
        }
        let statusBar = StatusBarController(content: popoverView)
        let clipboardWatcher = ClipboardWatcher { [weak self] text in
            self?.show(text: text)
        }
        clipboardWatcher.start()

        self.statusBar = statusBar
        self.clipboardWatcher = clipboardWatcher
    }

    private func show(text: String) {
        store.receive(text: text)
        statusBar?.show()
    }

    private func translateScreenSelection() {
        guard let statusBar, !statusBar.isBusy else { return }
        statusBar.close()
        statusBar.isBusy = true
        Task {
            defer { statusBar.isBusy = false }
            do {
                guard let text = try await ScreenTextCapture.captureText() else { return }
                if text.isEmpty {
                    NSSound.beep()
                } else {
                    show(text: text)
                }
            } catch {
                NSSound.beep()
            }
        }
    }
}
