import XCTest
@testable import CopyCopyGo

final class SourceLanguageDetectorTests: XCTestCase {
    func testDetectsEnglish() {
        XCTAssertEqual(SourceLanguageDetector.detect("Good morning, how are you today?")?.languageCode?.identifier, "en")
    }

    func testDetectsGerman() {
        XCTAssertEqual(SourceLanguageDetector.detect("Guten Morgen, wie geht es dir heute?")?.languageCode?.identifier, "de")
    }

    func testReturnsNilWhenThereIsNoLanguage() {
        XCTAssertNil(SourceLanguageDetector.detect("12345"))
    }
}
