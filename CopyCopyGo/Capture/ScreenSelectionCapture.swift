import Foundation

enum ScreenSelectionCapture {
    /// Returns nil when the user cancels the selection.
    static func captureImage() async throws -> URL? {
        let imageURL = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).png")
        let process = Process()
        process.executableURL = URL(filePath: "/usr/sbin/screencapture")
        process.arguments = ["-i", "-x", imageURL.path(percentEncoded: false)]

        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            process.terminationHandler = { _ in continuation.resume() }
            do {
                try process.run()
            } catch {
                continuation.resume(throwing: error)
            }
        }

        return FileManager.default.fileExists(atPath: imageURL.path(percentEncoded: false)) ? imageURL : nil
    }
}
