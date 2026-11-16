# Step 4: Native macOS Tab

> **Do not edit this document after it's generated, except to tick a progress
> checkbox (`- [ ]` → `- [x]`).** It was produced by a planning skill. Any other
> edit — to scope, steps, requirements, or wording — needs explicit user
> approval first. Once the described work is implemented, treat this document as
> possibly out of date: the code, tests, and non-planning docs are the source of
> truth, not this file.

> Read `step-000-overview.md` in this directory before starting. It has the
> goal, architecture, workflow settings, global constraints, and leftovers protocol that apply
> to every step. This file assumes you have read it.

**Depends on:** `step-001-project-and-engine-urls.md`

**Files:**

- Create: `CopyCopyGo/Popover/NativeTranslationState.swift`
- Create: `CopyCopyGo/Popover/NativeTab.swift`
- Test: `CopyCopyGoTests/NativeTranslationStateTests.swift`

**Interfaces:**

- Consumes (from step 1, in `CopyCopyGo/Translation/`):
  - `enum SourceLanguageDetector { static func detect(_ text: String) -> Locale.Language? }`
    (wraps `NLLanguageRecognizer`, returns `nil` when undetermined).
- Produces:
  - `enum NativeTranslationState: Equatable` with cases
    `preparing, translating, translated(String), couldNotDetect, notSupported, failed(String)`,
    `var statusMessage: String?`, and
    `static func afterAvailabilityCheck(_ status: LanguageAvailability.Status) -> NativeTranslationState`.
  - `struct NativeTab: View` with `init(text: String, target: Locale.Language)`.
    It fills whatever frame its parent gives it. Step 5 places it in the
    375×667 content area, and only for targets that have an Apple language
    (`TargetLanguage.appleLanguage` is optional).

## Behaviour (from the spec)

| Case | Behaviour |
|---|---|
| Source language cannot be detected | Shows "Couldn't detect language" |
| Language pair not supported by Apple | Shows "Not supported" |
| Apple language pack not installed | The system download prompt appears through `translationTask` |
| Translation throws | Shows the error's `localizedDescription` |

The macOS tab gets the full text, never the 5,000-character cut used for web
URLs. It runs fully on device.

Flow: detect the source with `SourceLanguageDetector`, check the pair with
`LanguageAvailability().status(from:to:)`, then set a
`TranslationSession.Configuration`. Setting it triggers `.translationTask`,
which shows Apple's download prompt when the pack is `.supported` but not
installed, then hands over a session.

## Actions

- [x] **Action 1: Write the failing tests**

`CopyCopyGoTests/NativeTranslationStateTests.swift`:

```swift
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
```

- [x] **Action 2: Run the tests to make sure they fail**

Run: `xcodegen generate`, then the test command from the overview with `-only-testing:CopyCopyGoTests/NativeTranslationStateTests`.
Expected: FAIL with `cannot find 'NativeTranslationState' in scope`.

- [x] **Action 3: Implement `NativeTranslationState`**

`CopyCopyGo/Popover/NativeTranslationState.swift`:

```swift
import Translation

enum NativeTranslationState: Equatable {
    case preparing
    case translating
    case translated(String)
    case couldNotDetect
    case notSupported
    case failed(String)

    static func afterAvailabilityCheck(_ status: LanguageAvailability.Status) -> NativeTranslationState {
        status == .unsupported ? .notSupported : .translating
    }

    var statusMessage: String? {
        switch self {
        case .couldNotDetect: "Couldn't detect language"
        case .notSupported: "Not supported"
        case .failed(let message): message
        case .preparing, .translating, .translated: nil
        }
    }
}
```

- [x] **Action 4: Run the tests and make sure they pass**

Run: the test command with `-only-testing:CopyCopyGoTests/NativeTranslationStateTests`.
Expected: PASS, exit 0, no warnings.

- [x] **Action 5: Commit**

```bash
git add CopyCopyGo/Popover/NativeTranslationState.swift CopyCopyGoTests/NativeTranslationStateTests.swift
git commit -m "feat: model the native translation states"
```

- [x] **Action 6: Implement `NativeTab`**

`CopyCopyGo/Popover/NativeTab.swift`:

```swift
import SwiftUI
import Translation

struct NativeTab: View {
    let text: String
    let target: Locale.Language

    @State private var state = NativeTranslationState.preparing
    @State private var configuration: TranslationSession.Configuration?

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .task { await prepare() }
            .translationTask(configuration) { session in
                await translate(using: session)
            }
    }

    @ViewBuilder
    private var content: some View {
        if case .translated(let translation) = state {
            ScrollView {
                Text(translation)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
        } else if let message = state.statusMessage {
            Text(message)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding()
        } else {
            ProgressView()
        }
    }

    private func prepare() async {
        guard let source = SourceLanguageDetector.detect(text) else {
            state = .couldNotDetect
            return
        }
        let status = await LanguageAvailability().status(from: source, to: target)
        state = .afterAvailabilityCheck(status)
        if state == .translating {
            configuration = TranslationSession.Configuration(source: source, target: target)
        }
    }

    private func translate(using session: TranslationSession) async {
        do {
            state = .translated(try await session.translate(text).targetText)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}

#Preview {
    NativeTab(text: "Good morning, how are you today?", target: Locale.Language(identifier: "de"))
        .frame(width: 375, height: 667)
}
```

- [x] **Action 7: Build and run all tests**

Run: `xcodegen generate`, then the build command, then the full test command from the overview.
Expected: both exit 0, no warnings.

If Swift 6 reports a data race error about sending `session` (the
`TranslationSession` type may not be `Sendable` in this SDK), change
`import Translation` to `@preconcurrency import Translation` in
`NativeTab.swift` only, then rebuild. Do not add `@unchecked Sendable` or
`nonisolated(unsafe)`.

- [x] **Action 8: Commit**

```bash
git add CopyCopyGo/Popover/NativeTab.swift
git commit -m "feat: translate on device in the macOS tab"
```

## Wrap-Up

- [x] Check this step off in the Steps list of `step-000-overview.md`
- [ ] Only if something could not be finished: record it in
      `step-999-leftovers.md` per the overview's Leftovers Protocol
- [x] Commit the check-off (and any leftovers entry), per the overview's Workflow section
