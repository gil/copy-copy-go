import Foundation
import NaturalLanguage

enum SourceLanguageDetector {
    static func detect(_ text: String) -> Locale.Language? {
        guard let language = NLLanguageRecognizer.dominantLanguage(for: text),
              language != .undetermined
        else { return nil }
        return Locale.Language(identifier: language.rawValue)
    }
}
