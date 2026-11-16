import XCTest
@testable import CopyCopyGo

final class EngineURLTests: XCTestCase {
    private let specialText = "a?b&c#d/e\nf 😀"
    private let encodedSpecialText = "a%3Fb%26c%23d%2Fe%0Af%20%F0%9F%98%80"
    private let englishSentence = "Good morning, how are you today?"
    private let encodedEnglishSentence = "Good%20morning%2C%20how%20are%20you%20today%3F"
    private let germanSentence = "Guten Morgen, wie geht es dir heute?"
    private let encodedGermanSentence = "Guten%20Morgen%2C%20wie%20geht%20es%20dir%20heute%3F"

    private func language(_ id: String) -> TargetLanguage {
        TargetLanguage(id: id)!
    }

    func testGoogleURL() {
        XCTAssertEqual(
            EngineURL.google(text: "Hello", target: language("de"))?.absoluteString,
            "https://translate.google.com/?sl=auto&tl=de&text=Hello&op=translate"
        )
    }

    func testGoogleURLUsesGoogleLanguageCode() {
        XCTAssertEqual(
            EngineURL.google(text: "Hello", target: language("zh-Hant"))?.absoluteString,
            "https://translate.google.com/?sl=auto&tl=zh-TW&text=Hello&op=translate"
        )
        XCTAssertEqual(
            EngineURL.google(text: "Hello", target: language("he"))?.absoluteString,
            "https://translate.google.com/?sl=auto&tl=iw&text=Hello&op=translate"
        )
    }

    func testDeepLURLUsesDetectedSource() {
        XCTAssertEqual(
            EngineURL.deepL(text: englishSentence, target: language("ja"))?.absoluteString,
            "https://www.deepl.com/translator#en/ja/\(encodedEnglishSentence)"
        )
        XCTAssertEqual(
            EngineURL.deepL(text: germanSentence, target: language("ja"))?.absoluteString,
            "https://www.deepl.com/translator#de/ja/\(encodedGermanSentence)"
        )
    }

    func testDeepLURLUsesDeepLLanguageCode() {
        XCTAssertEqual(
            EngineURL.deepL(text: englishSentence, target: language("pt-BR"))?.absoluteString,
            "https://www.deepl.com/translator#en/pt-br/\(encodedEnglishSentence)"
        )
    }

    func testDeepLFallsBackToEnglishWhenNoLanguageIsDetected() {
        XCTAssertEqual(
            EngineURL.deepL(text: "12345", target: language("de"))?.absoluteString,
            "https://www.deepl.com/translator#en/de-de/12345"
        )
    }

    func testNoURLWhenTheEngineLacksTheTarget() {
        XCTAssertNil(EngineURL.google(text: "Hello", target: language("an")))
        XCTAssertNil(EngineURL.deepL(text: "Hello", target: language("th")))
    }

    func testEncodesSpecialCharacters() {
        XCTAssertEqual(EngineURL.encode(specialText), encodedSpecialText)
    }

    func testSpecialCharactersSurviveInGoogleURL() {
        let url = EngineURL.google(text: specialText, target: language("fr"))!
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        XCTAssertEqual(components?.queryItems?.first { $0.name == "text" }?.value, specialText)
        XCTAssertEqual(components?.queryItems?.first { $0.name == "op" }?.value, "translate")
        XCTAssertNil(components?.fragment)
    }

    func testSpecialCharactersSurviveInDeepLURL() {
        let url = EngineURL.deepL(text: specialText, target: language("fr"))!
        XCTAssertTrue(url.absoluteString.hasSuffix("/fr-fr/\(encodedSpecialText)"))
        XCTAssertNil(url.query())
    }

    func testTruncatesToMaxLength() {
        let text = String(repeating: "a", count: EngineURL.maxTextLength + 1)
        XCTAssertEqual(EngineURL.encode(text), String(repeating: "a", count: 5_000))
    }

    func testTruncatesByCharacterNotByByte() {
        let text = String(repeating: "😀", count: EngineURL.maxTextLength + 1)
        XCTAssertEqual(EngineURL.encode(text).removingPercentEncoding?.count, 5_000)
    }

    func testShortTextIsNotTruncated() {
        XCTAssertEqual(EngineURL.encode("Hello"), "Hello")
    }
}
