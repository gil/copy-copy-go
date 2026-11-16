import Foundation

enum EngineURL {
    static let maxTextLength = 5_000

    static func google(text: String, target: TargetLanguage) -> URL? {
        guard let code = target.googleCode else { return nil }
        return URL(string: "https://translate.google.com/?sl=auto&tl=\(code)&text=\(encode(text))&op=translate")
    }

    static func deepL(text: String, target: TargetLanguage) -> URL? {
        guard let code = target.deepLCode else { return nil }
        return URL(string: "https://www.deepl.com/translator#\(deepLSource(for: text))/\(code)/\(encode(text))")
    }

    static func encode(_ text: String) -> String {
        String(text.prefix(maxTextLength)).addingPercentEncoding(withAllowedCharacters: .urlUnreserved)!
    }

    // DeepL shows nothing for `auto` in the fragment, but it corrects a wrong source on its own.
    private static func deepLSource(for text: String) -> String {
        SourceLanguageDetector.detect(text)?.languageCode?.identifier ?? "en"
    }
}

private extension CharacterSet {
    static let urlUnreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
}
