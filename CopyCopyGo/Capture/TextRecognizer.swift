import Foundation
import Vision

enum TextRecognizer {
    /// The first recognition per app build compiles Neural Engine models, which takes up to about 30s.
    /// macOS caches them per binary, so later recognitions take under 0.1s.
    static func recognizeText(in imageURL: URL) async throws -> String {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        let observations = try await request.perform(on: imageURL)
        return observations
            .compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: "\n")
    }
}
