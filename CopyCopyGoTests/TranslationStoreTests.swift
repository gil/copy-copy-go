import XCTest
@testable import CopyCopyGo

final class TranslationStoreTests: XCTestCase {
    @MainActor
    private func makeSettings(preferredEngine: Engine = .google, target: String = "en-US") -> Settings {
        let settings = Settings(defaults: makeTemporaryDefaults(), preferredLanguages: ["en-US"])
        settings.preferredEngine = preferredEngine
        settings.targetLanguage = TargetLanguage(id: target)!
        return settings
    }

    @MainActor
    func testStartsEmptyOnPreferredEngine() {
        let store = TranslationStore(settings: makeSettings(preferredEngine: .deepL))
        XCTAssertNil(store.text)
        XCTAssertEqual(store.activeEngine, .deepL)
        XCTAssertEqual(store.loadedEngines, [])
        XCTAssertEqual(store.generation, 0)
    }

    @MainActor
    func testReceiveSetsTextAndLoadsOnlyPreferredEngine() {
        let store = TranslationStore(settings: makeSettings(preferredEngine: .macOS))
        store.receive(text: "Hello")
        XCTAssertEqual(store.text, "Hello")
        XCTAssertEqual(store.activeEngine, .macOS)
        XCTAssertEqual(store.loadedEngines, [.macOS])
        XCTAssertEqual(store.generation, 1)
    }

    @MainActor
    func testSelectingATabLoadsIt() {
        let store = TranslationStore(settings: makeSettings())
        store.receive(text: "Hello")
        store.activeEngine = .deepL
        XCTAssertEqual(store.loadedEngines, [.google, .deepL])
    }

    @MainActor
    func testSwitchingTabsKeepsTextLoadedTabsAndGeneration() {
        let store = TranslationStore(settings: makeSettings())
        store.receive(text: "Hello")
        store.activeEngine = .deepL
        store.activeEngine = .google
        XCTAssertEqual(store.text, "Hello")
        XCTAssertEqual(store.activeEngine, .google)
        XCTAssertEqual(store.loadedEngines, [.google, .deepL])
        XCTAssertEqual(store.generation, 1)
    }

    @MainActor
    func testNewTextResetsLoadedTabsAndReturnsToPreferredEngine() {
        let store = TranslationStore(settings: makeSettings())
        store.receive(text: "Hello")
        store.activeEngine = .deepL
        store.activeEngine = .macOS

        store.receive(text: "World")
        XCTAssertEqual(store.text, "World")
        XCTAssertEqual(store.activeEngine, .google)
        XCTAssertEqual(store.loadedEngines, [.google])
        XCTAssertEqual(store.generation, 2)
    }

    @MainActor
    func testSameTextAgainStillResets() {
        let store = TranslationStore(settings: makeSettings())
        store.receive(text: "Hello")
        store.activeEngine = .deepL

        store.receive(text: "Hello")
        XCTAssertEqual(store.loadedEngines, [.google])
        XCTAssertEqual(store.generation, 2)
    }

    @MainActor
    func testNewTextUsesCurrentPreferredEngine() {
        let settings = makeSettings()
        let store = TranslationStore(settings: settings)
        settings.preferredEngine = .deepL

        store.receive(text: "Hello")
        XCTAssertEqual(store.activeEngine, .deepL)
        XCTAssertEqual(store.loadedEngines, [.deepL])
    }

    @MainActor
    func testOffersOnlyEnginesThatSupportTheTarget() {
        let store = TranslationStore(settings: makeSettings(target: "sw"))
        store.receive(text: "Hello")
        XCTAssertEqual(store.availableEngines, [.google, .deepL])
    }

    @MainActor
    func testFallsBackToFirstAvailableEngineWhenPreferredIsMissing() {
        let store = TranslationStore(settings: makeSettings(preferredEngine: .macOS, target: "sw"))
        XCTAssertEqual(store.activeEngine, .google)

        store.receive(text: "Hello")
        XCTAssertEqual(store.activeEngine, .google)
        XCTAssertEqual(store.loadedEngines, [.google])
    }

    @MainActor
    func testFallsBackToDeepLWhenOnlyDeepLSupportsTheTarget() {
        let store = TranslationStore(settings: makeSettings(target: "an"))
        store.receive(text: "Hello")
        XCTAssertEqual(store.availableEngines, [.deepL])
        XCTAssertEqual(store.activeEngine, .deepL)
    }

    @MainActor
    func testKeepsTheTargetOfTheCurrentText() {
        let settings = makeSettings()
        let store = TranslationStore(settings: settings)
        store.receive(text: "Hello")

        settings.targetLanguage = TargetLanguage(id: "an")!
        XCTAssertEqual(store.target.id, "en-US")
        XCTAssertEqual(store.availableEngines, [.google, .deepL, .macOS])

        store.receive(text: "World")
        XCTAssertEqual(store.target.id, "an")
        XCTAssertEqual(store.availableEngines, [.deepL])
    }
}
