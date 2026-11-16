import XCTest
@testable import CopyCopyGo

final class SettingsTests: XCTestCase {
    @MainActor
    func testDefaultsToGoogleAndSystemLanguage() {
        let settings = Settings(defaults: makeTemporaryDefaults(), preferredLanguages: ["fr-FR"])
        XCTAssertEqual(settings.preferredEngine, .google)
        XCTAssertEqual(settings.targetLanguage.id, "fr")
    }

    @MainActor
    func testDefaultsToEnglishWhenSystemLanguageIsNotListed() {
        let settings = Settings(defaults: makeTemporaryDefaults(), preferredLanguages: ["kw-GB"])
        XCTAssertEqual(settings.targetLanguage, .english)
    }

    @MainActor
    func testSavesAndLoads() {
        let defaults = makeTemporaryDefaults()
        let settings = Settings(defaults: defaults, preferredLanguages: ["fr-FR"])
        settings.preferredEngine = .deepL
        settings.targetLanguage = TargetLanguage(id: "ja")!

        let reloaded = Settings(defaults: defaults, preferredLanguages: ["fr-FR"])
        XCTAssertEqual(reloaded.preferredEngine, .deepL)
        XCTAssertEqual(reloaded.targetLanguage.id, "ja")
    }

    @MainActor
    func testIgnoresUnknownStoredValues() {
        let defaults = makeTemporaryDefaults()
        defaults.set("bing", forKey: "preferredEngine")
        defaults.set("klingon", forKey: "targetLanguage")

        let settings = Settings(defaults: defaults, preferredLanguages: ["de-DE"])
        XCTAssertEqual(settings.preferredEngine, .google)
        XCTAssertEqual(settings.targetLanguage.id, "de")
    }
}
