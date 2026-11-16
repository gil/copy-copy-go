import XCTest
@testable import CopyCopyGo

final class TargetLanguageTests: XCTestCase {
    private func language(_ id: String) -> TargetLanguage {
        TargetLanguage(id: id)!
    }

    private func match(_ identifier: String) -> String? {
        TargetLanguage.matching(Locale.Language(identifier: identifier))?.id
    }

    func testFindsLanguageByID() {
        XCTAssertEqual(TargetLanguage(id: "de")?.name, "German")
        XCTAssertNil(TargetLanguage(id: "klingon"))
    }

    func testIDsAreUnique() {
        XCTAssertEqual(Set(TargetLanguage.all.map(\.id)).count, TargetLanguage.all.count)
    }

    func testEveryLanguageHasAnEngine() {
        for language in TargetLanguage.all {
            XCTAssertFalse(language.engines.isEmpty, language.id)
        }
    }

    func testEnginesFollowAvailableCodes() {
        XCTAssertEqual(language("de").engines, [.google, .deepL, .macOS])
        XCTAssertEqual(language("sw").engines, [.google, .deepL])
        XCTAssertEqual(language("th").engines, [.google, .macOS])
        XCTAssertEqual(language("an").engines, [.deepL])
    }

    func testMatchesExactRegionalVariant() {
        XCTAssertEqual(match("en-GB"), "en-GB")
        XCTAssertEqual(match("pt-PT"), "pt-PT")
        XCTAssertEqual(match("fr-CA"), "fr-CA")
        XCTAssertEqual(match("de-CH"), "de-CH")
        XCTAssertEqual(match("fa-AF"), "fa-AF")
    }

    func testFallsBackToDefaultVariantForOtherRegions() {
        XCTAssertEqual(match("en"), "en-US")
        XCTAssertEqual(match("en-AU"), "en-US")
        XCTAssertEqual(match("pt"), "pt-BR")
        XCTAssertEqual(match("de-AT"), "de")
        XCTAssertEqual(match("fr-BE"), "fr")
        XCTAssertEqual(match("es-ES"), "es")
        XCTAssertEqual(match("fa-IR"), "fa")
    }

    func testMatchesLatinAmericanSpanishAcrossTheAmericas() {
        XCTAssertEqual(match("es-MX"), "es-419")
        XCTAssertEqual(match("es-AR"), "es-419")
        XCTAssertEqual(match("es-US"), "es-419")
    }

    func testMatchesChineseByScriptThenRegion() {
        XCTAssertEqual(match("zh-Hans-CN"), "zh-Hans")
        XCTAssertEqual(match("zh-Hant-TW"), "zh-Hant")
        XCTAssertEqual(match("zh-TW"), "zh-Hant")
        XCTAssertEqual(match("zh-HK"), "zh-Hant")
        XCTAssertEqual(match("zh"), "zh-Hans")
    }

    func testMatchesScriptVariant() {
        XCTAssertEqual(match("pa-PK"), "pa-Arab")
        XCTAssertEqual(match("pa-IN"), "pa")
        XCTAssertEqual(match("ms"), "ms")
    }

    func testDoesNotMatchUnlistedLanguage() {
        XCTAssertNil(match("kw"))
    }

    func testSystemDefaultUsesFirstPreferredLanguage() {
        XCTAssertEqual(TargetLanguage.systemDefault(preferredLanguages: ["fr-FR", "de-DE"]), language("fr"))
    }

    func testSystemDefaultFallsBackToEnglish() {
        XCTAssertEqual(TargetLanguage.systemDefault(preferredLanguages: ["kw-GB"]), .english)
        XCTAssertEqual(TargetLanguage.systemDefault(preferredLanguages: []), .english)
        XCTAssertEqual(TargetLanguage.english.id, "en-US")
    }

    func testAppleLanguageIsNilWhenAppleLacksTheTarget() {
        XCTAssertEqual(language("de").appleLanguage, Locale.Language(identifier: "de"))
        XCTAssertNil(language("sw").appleLanguage)
    }
}
