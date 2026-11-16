import Foundation

struct TargetLanguage: Hashable, Identifiable, Sendable {
    static let english = TargetLanguage(id: "en-US")!

    let id: String
    let name: String
    let googleCode: String?
    let deepLCode: String?
    private let appleIdentifier: String?

    init(_ id: String, _ name: String, google: String? = nil, deepL: String? = nil, apple: String? = nil) {
        self.id = id
        self.name = name
        googleCode = google
        deepLCode = deepL
        appleIdentifier = apple
    }

    init?(id: String) {
        guard let language = Self.all.first(where: { $0.id == id }) else { return nil }
        self = language
    }

    var appleLanguage: Locale.Language? {
        appleIdentifier.map(Locale.Language.init(identifier:))
    }

    var engines: [Engine] {
        Engine.allCases.filter(supports)
    }

    func supports(_ engine: Engine) -> Bool {
        switch engine {
        case .google: googleCode != nil
        case .deepL: deepLCode != nil
        case .macOS: appleIdentifier != nil
        }
    }

    static func matching(_ language: Locale.Language) -> TargetLanguage? {
        let wanted = language.maximal
        guard let languageCode = wanted.languageCode else { return nil }

        let sameLanguage = all.filter { $0.locale.languageCode == languageCode }
        let sameScript = sameLanguage.filter { $0.locale.script == wanted.script }
        let candidates = sameScript.isEmpty ? sameLanguage : sameScript
        let defaultRegion = Locale.Language(languageCode: languageCode, script: nil, region: nil).maximal.region

        return candidates.first { $0.locale.region == wanted.region }
            ?? candidates.first { $0.locale.region == .latinAmerica && wanted.region?.continent == .americas }
            ?? candidates.first { $0.locale.region == defaultRegion }
            ?? candidates.first
    }

    static func systemDefault(preferredLanguages: [String] = Locale.preferredLanguages) -> TargetLanguage {
        preferredLanguages.first.flatMap { matching(Locale.Language(identifier: $0)) } ?? .english
    }

    private var locale: Locale.Language {
        Locale.Language(identifier: id).maximal
    }
}

private extension Locale.Language {
    var maximal: Locale.Language {
        Locale.Language(identifier: maximalIdentifier)
    }
}

private extension Locale.Region {
    static let latinAmerica = Locale.Region("419")
    static let americas = Locale.Region("019")
}
