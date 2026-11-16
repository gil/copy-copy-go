import Foundation

struct DoubleCopyDetector {
    static let maxInterval: TimeInterval = 0.5

    private var pendingCopy: (text: String, time: TimeInterval)?

    mutating func registerChange(text: String?, at time: TimeInterval) -> Bool {
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            pendingCopy = nil
            return false
        }
        if let pendingCopy, pendingCopy.text == text, time - pendingCopy.time <= Self.maxInterval {
            self.pendingCopy = nil
            return true
        }
        pendingCopy = (text, time)
        return false
    }
}
