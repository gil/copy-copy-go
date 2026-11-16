import AppKit
import XCTest
@testable import CopyCopyGo

final class TextRecognizerTests: XCTestCase {
    private var imageURL: URL!

    override func setUp() {
        imageURL = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).png")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: imageURL)
    }

    private func writeImage(lines: [String]) throws {
        let image = NSImage(size: CGSize(width: 800, height: 200), flipped: true) { rect in
            NSColor.white.setFill()
            rect.fill()
            let attributes: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 48), .foregroundColor: NSColor.black]
            for (index, line) in lines.enumerated() {
                line.draw(at: CGPoint(x: 20, y: 20 + 100 * CGFloat(index)), withAttributes: attributes)
            }
            return true
        }
        let bitmap = try XCTUnwrap(image.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:)))
        try XCTUnwrap(bitmap.representation(using: .png, properties: [:])).write(to: imageURL)
    }

    func testRecognizesTextLineByLine() async throws {
        try writeImage(lines: ["Good morning", "Guten Morgen"])
        let text = try await TextRecognizer.recognizeText(in: imageURL)
        XCTAssertEqual(text, "Good morning\nGuten Morgen")
    }

    func testReturnsEmptyTextForABlankImage() async throws {
        try writeImage(lines: [])
        let text = try await TextRecognizer.recognizeText(in: imageURL)
        XCTAssertEqual(text, "")
    }
}
