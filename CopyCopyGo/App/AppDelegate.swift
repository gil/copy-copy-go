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
        let statusBar = StatusBarController(content: PopoverView(store: store, settings: settings))
        let clipboardWatcher = ClipboardWatcher { [store] text in
            store.receive(text: text)
            statusBar.show()
        }
        clipboardWatcher.start()

        self.statusBar = statusBar
        self.clipboardWatcher = clipboardWatcher
    }
}
