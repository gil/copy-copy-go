import XCTest
@testable import CopyCopyGo

final class SettingsTests: XCTestCase {
    @MainActor
    func testDefaultsToGoogleSystemLanguageAndComfortableSize() {
        let settings = Settings(defaults: makeTemporaryDefaults(), preferredLanguages: ["fr-FR"])
        XCTAssertEqual(settings.preferredEngine, .google)
        XCTAssertEqual(settings.targetLanguage.id, "fr")
        XCTAssertEqual(settings.popoverSize, .comfortable)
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
        settings.popoverSize = .compact

        let reloaded = Settings(defaults: defaults, preferredLanguages: ["fr-FR"])
        XCTAssertEqual(reloaded.preferredEngine, .deepL)
        XCTAssertEqual(reloaded.targetLanguage.id, "ja")
        XCTAssertEqual(reloaded.popoverSize, .compact)
    }

    @MainActor
    func testIgnoresUnknownStoredValues() {
        let defaults = makeTemporaryDefaults()
        defaults.set("bing", forKey: "preferredEngine")
        defaults.set("klingon", forKey: "targetLanguage")
        defaults.set("huge", forKey: "popoverSize")

        let settings = Settings(defaults: defaults, preferredLanguages: ["de-DE"])
        XCTAssertEqual(settings.preferredEngine, .google)
        XCTAssertEqual(settings.targetLanguage.id, "de")
        XCTAssertEqual(settings.popoverSize, .comfortable)
    }
}
