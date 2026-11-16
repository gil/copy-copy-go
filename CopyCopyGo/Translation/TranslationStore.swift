import Observation

@MainActor
@Observable
final class TranslationStore {
    @ObservationIgnored private let settings: Settings

    private(set) var text: String?
    private(set) var target: TargetLanguage
    private(set) var loadedEngines: Set<Engine> = []
    private(set) var generation = 0

    var activeEngine: Engine {
        didSet {
            if text != nil {
                loadedEngines.insert(activeEngine)
            }
        }
    }

    var availableEngines: [Engine] {
        target.engines
    }

    init(settings: Settings) {
        self.settings = settings
        target = settings.targetLanguage
        activeEngine = Self.startingEngine(preferred: settings.preferredEngine, target: settings.targetLanguage)
    }

    func receive(text: String) {
        self.text = text
        target = settings.targetLanguage
        generation += 1
        loadedEngines = []
        activeEngine = Self.startingEngine(preferred: settings.preferredEngine, target: target)
    }

    private static func startingEngine(preferred: Engine, target: TargetLanguage) -> Engine {
        target.supports(preferred) ? preferred : target.engines.first ?? preferred
    }
}
