import Foundation

enum ScreenTextCapture {
    /// Returns nil when the user cancels the selection.
    static func captureText() async throws -> String? {
        guard let imageURL = try await ScreenSelectionCapture.captureImage() else { return nil }
        defer { try? FileManager.default.removeItem(at: imageURL) }
        return try await TextRecognizer.recognizeText(in: imageURL)
    }
}
