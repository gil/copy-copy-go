import Translation
import XCTest
@testable import CopyCopyGo

final class NativeTranslationStateTests: XCTestCase {
    func testUnsupportedPairIsNotSupported() {
        XCTAssertEqual(NativeTranslationState.afterAvailabilityCheck(.unsupported), .notSupported)
    }

    func testInstalledPairTranslates() {
        XCTAssertEqual(NativeTranslationState.afterAvailabilityCheck(.installed), .translating)
    }

    func testSupportedButNotInstalledPairTranslates() {
        XCTAssertEqual(NativeTranslationState.afterAvailabilityCheck(.supported), .translating)
    }

    func testStatusMessages() {
        XCTAssertEqual(NativeTranslationState.couldNotDetect.statusMessage, "Couldn't detect language")
        XCTAssertEqual(NativeTranslationState.notSupported.statusMessage, "Not supported")
        XCTAssertEqual(NativeTranslationState.failed("Offline").statusMessage, "Offline")
        XCTAssertNil(NativeTranslationState.preparing.statusMessage)
        XCTAssertNil(NativeTranslationState.translating.statusMessage)
        XCTAssertNil(NativeTranslationState.translated("Hallo").statusMessage)
    }
}
