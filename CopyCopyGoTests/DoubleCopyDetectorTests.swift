import XCTest
@testable import CopyCopyGo

final class DoubleCopyDetectorTests: XCTestCase {
    func testSameTextWithinHalfSecondFires() {
        var detector = DoubleCopyDetector()
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.0))
        XCTAssertTrue(detector.registerChange(text: "Hello", at: 10.3))
    }

    func testSameTextExactlyHalfSecondApartFires() {
        var detector = DoubleCopyDetector()
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.0))
        XCTAssertTrue(detector.registerChange(text: "Hello", at: 10.5))
    }

    func testSameTextAfterHalfSecondDoesNotFire() {
        var detector = DoubleCopyDetector()
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.0))
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.6))
    }

    func testDifferentTextDoesNotFire() {
        var detector = DoubleCopyDetector()
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.0))
        XCTAssertFalse(detector.registerChange(text: "World", at: 10.2))
    }

    func testEmptyTextDoesNotFire() {
        var detector = DoubleCopyDetector()
        XCTAssertFalse(detector.registerChange(text: "", at: 10.0))
        XCTAssertFalse(detector.registerChange(text: "", at: 10.2))
    }

    func testWhitespaceOnlyTextDoesNotFire() {
        var detector = DoubleCopyDetector()
        XCTAssertFalse(detector.registerChange(text: " \n\t", at: 10.0))
        XCTAssertFalse(detector.registerChange(text: " \n\t", at: 10.2))
    }

    func testNonTextChangeBreaksThePair() {
        var detector = DoubleCopyDetector()
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.0))
        XCTAssertFalse(detector.registerChange(text: nil, at: 10.1))
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.2))
    }

    func testThirdQuickCopyAfterFireDoesNotFire() {
        var detector = DoubleCopyDetector()
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.0))
        XCTAssertTrue(detector.registerChange(text: "Hello", at: 10.2))
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.4))
    }

    func testFourthQuickCopyFiresAgain() {
        var detector = DoubleCopyDetector()
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.0))
        XCTAssertTrue(detector.registerChange(text: "Hello", at: 10.2))
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.4))
        XCTAssertTrue(detector.registerChange(text: "Hello", at: 10.6))
    }

    func testSlowCopyThenQuickCopyFires() {
        var detector = DoubleCopyDetector()
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 10.0))
        XCTAssertFalse(detector.registerChange(text: "Hello", at: 11.0))
        XCTAssertTrue(detector.registerChange(text: "Hello", at: 11.3))
    }
}
