import AppKit

@MainActor
final class ClipboardWatcher {
    private static let pollInterval: TimeInterval = 0.1

    private let pasteboard: NSPasteboard
    private let onDoubleCopy: @MainActor (String) -> Void
    private var detector = DoubleCopyDetector()
    private var lastChangeCount: Int
    private var timer: Timer?

    init(pasteboard: NSPasteboard = .general, onDoubleCopy: @escaping @MainActor (String) -> Void) {
        self.pasteboard = pasteboard
        self.onDoubleCopy = onDoubleCopy
        lastChangeCount = pasteboard.changeCount
    }

    func start() {
        timer = Timer.scheduledTimer(withTimeInterval: Self.pollInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
    }

    private func poll() {
        let changeCount = pasteboard.changeCount
        guard changeCount != lastChangeCount else { return }
        lastChangeCount = changeCount

        let text = pasteboard.string(forType: .string)
        if detector.registerChange(text: text, at: ProcessInfo.processInfo.systemUptime), let text {
            onDoubleCopy(text)
        }
    }
}
