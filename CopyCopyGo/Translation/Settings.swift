import Foundation
import Observation

@MainActor
@Observable
final class Settings {
    private enum Key {
        static let preferredEngine = "preferredEngine"
        static let targetLanguage = "targetLanguage"
    }

    @ObservationIgnored private let defaults: UserDefaults

    var preferredEngine: Engine {
        didSet { defaults.set(preferredEngine.rawValue, forKey: Key.preferredEngine) }
    }

    var targetLanguage: TargetLanguage {
        didSet { defaults.set(targetLanguage.id, forKey: Key.targetLanguage) }
    }

    init(defaults: UserDefaults = .standard, preferredLanguages: [String] = Locale.preferredLanguages) {
        self.defaults = defaults
        preferredEngine = defaults.string(forKey: Key.preferredEngine).flatMap(Engine.init(rawValue:)) ?? .google
        targetLanguage = defaults.string(forKey: Key.targetLanguage).flatMap(TargetLanguage.init(id:))
            ?? .systemDefault(preferredLanguages: preferredLanguages)
    }
}
