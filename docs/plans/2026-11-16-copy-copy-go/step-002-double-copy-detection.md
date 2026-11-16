# Step 2: Double Copy Detection

> **Do not edit this document after it's generated, except to tick a progress
> checkbox (`- [ ]` → `- [x]`).** It was produced by a planning skill. Any other
> edit — to scope, steps, requirements, or wording — needs explicit user
> approval first. Once the described work is implemented, treat this document as
> possibly out of date: the code, tests, and non-planning docs are the source of
> truth, not this file.

> Read `step-000-overview.md` in this directory before starting. It has the
> goal, architecture, workflow settings, global constraints, and leftovers protocol that apply
> to every step. This file assumes you have read it.

**Depends on:** `step-001-project-and-engine-urls.md` (the XcodeGen project and test target)

**Files:**

- Create: `CopyCopyGo/Clipboard/DoubleCopyDetector.swift`
- Create: `CopyCopyGo/Clipboard/ClipboardWatcher.swift`
- Test: `CopyCopyGoTests/DoubleCopyDetectorTests.swift`

**Interfaces:**

- Consumes: nothing from earlier steps beyond the project setup.
- Produces:
  - `struct DoubleCopyDetector` with `static let maxInterval: TimeInterval = 0.5` and
    `mutating func registerChange(text: String?, at time: TimeInterval) -> Bool`.
    Returns `true` when this change completes a double copy.
  - `@MainActor final class ClipboardWatcher` with
    `init(pasteboard: NSPasteboard = .general, onDoubleCopy: @escaping @MainActor (String) -> Void)` and
    `func start()`.

## Rules (from the spec)

- A trigger fires when two consecutive clipboard changes both contain the same
  string, and the second change happens no more than 0.5 s after the first.
- Ignored: non-text content, empty strings, strings that are only whitespace.
  An ignored change still breaks the pair, because the two text changes are no
  longer consecutive.
- After firing, the pair is consumed. A third quick copy does not fire again
  unless it is followed by a fourth one within 0.5 s.
- The clipboard is checked every 0.1 s using `NSPasteboard.general.changeCount`.

`time` is a monotonic clock value in seconds. The watcher passes
`ProcessInfo.processInfo.systemUptime`. Tests pass plain numbers.

## Actions

- [x] **Action 1: Write the failing tests**

`CopyCopyGoTests/DoubleCopyDetectorTests.swift`:

```swift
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
```

- [x] **Action 2: Run the tests to make sure they fail**

Run: `xcodegen generate`, then the test command from the overview with `-only-testing:CopyCopyGoTests/DoubleCopyDetectorTests`.
Expected: FAIL with `cannot find 'DoubleCopyDetector' in scope`.

- [x] **Action 3: Implement `DoubleCopyDetector`**

`CopyCopyGo/Clipboard/DoubleCopyDetector.swift`:

```swift
import Foundation

struct DoubleCopyDetector {
    static let maxInterval: TimeInterval = 0.5

    private var pendingCopy: (text: String, time: TimeInterval)?

    mutating func registerChange(text: String?, at time: TimeInterval) -> Bool {
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            pendingCopy = nil
            return false
        }
        if let pendingCopy, pendingCopy.text == text, time - pendingCopy.time <= Self.maxInterval {
            self.pendingCopy = nil
            return true
        }
        pendingCopy = (text, time)
        return false
    }
}
```

- [x] **Action 4: Run the tests and make sure they pass**

Run: the test command with `-only-testing:CopyCopyGoTests/DoubleCopyDetectorTests`.
Expected: PASS, exit 0, no warnings.

- [x] **Action 5: Commit**

```bash
git add CopyCopyGo/Clipboard/DoubleCopyDetector.swift CopyCopyGoTests/DoubleCopyDetectorTests.swift
git commit -m "feat: detect double copy of the same text"
```

- [ ] **Action 6: Implement `ClipboardWatcher`**

No unit test: it only glues a timer and `NSPasteboard` to the detector. It is
checked by hand in step 5.

`CopyCopyGo/Clipboard/ClipboardWatcher.swift`:

```swift
import AppKit

@MainActor
final class ClipboardWatcher {
    private static let pollInterval: TimeInterval = 0.1

    private let pasteboard: NSPasteboard
    private let onDoubleCopy: @MainActor (String) -> Void
    private var detector = DoubleCopyDetector()
    private var lastChangeCount: Int
    private var timer: Timer?

    init(pasteboard: NSPasteboard = .general, onDoubleCopy: @escaping @MainActor (String) -> Void) {
        self.pasteboard = pasteboard
        self.onDoubleCopy = onDoubleCopy
        lastChangeCount = pasteboard.changeCount
    }

    func start() {
        timer = Timer.scheduledTimer(withTimeInterval: Self.pollInterval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
    }

    private func poll() {
        let changeCount = pasteboard.changeCount
        guard changeCount != lastChangeCount else { return }
        lastChangeCount = changeCount

        let text = pasteboard.string(forType: .string)
        if detector.registerChange(text: text, at: ProcessInfo.processInfo.systemUptime), let text {
            onDoubleCopy(text)
        }
    }
}
```

- [ ] **Action 7: Build and run all tests**

Run: `xcodegen generate`, then the build command, then the full test command from the overview.
Expected: both exit 0, no warnings.

- [ ] **Action 8: Commit**

```bash
git add CopyCopyGo/Clipboard/ClipboardWatcher.swift
git commit -m "feat: poll the clipboard for double copies"
```

## Wrap-Up

- [ ] Check this step off in the Steps list of `step-000-overview.md`
- [ ] Only if something could not be finished: record it in
      `step-999-leftovers.md` per the overview's Leftovers Protocol
- [ ] Commit the check-off (and any leftovers entry), per the overview's Workflow section
