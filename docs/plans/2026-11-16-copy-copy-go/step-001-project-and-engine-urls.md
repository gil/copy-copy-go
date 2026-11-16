# Step 1: Project, Languages and Engine URLs

> **Do not edit this document after it's generated, except to tick a progress
> checkbox (`- [ ]` → `- [x]`).** It was produced by a planning skill. Any other
> edit — to scope, steps, requirements, or wording — needs explicit user
> approval first. Once the described work is implemented, treat this document as
> possibly out of date: the code, tests, and non-planning docs are the source of
> truth, not this file.

> Read `step-000-overview.md` in this directory before starting. It has the
> goal, architecture, workflow settings, global constraints, and leftovers protocol that apply
> to every step. This file assumes you have read it.

**Depends on:** none

**Files:**

- Create: `project.yml`
- Create: `.gitignore`
- Create: `CopyCopyGo/App/main.swift`
- Create: `CopyCopyGo/App/AppDelegate.swift` (empty shell, replaced in step 5)
- Create: `CopyCopyGo/Translation/Engine.swift`
- Create: `CopyCopyGo/Translation/TargetLanguage.swift`
- Create: `CopyCopyGo/Translation/SourceLanguageDetector.swift`
- Create: `CopyCopyGo/Translation/EngineURL.swift`
- Test: `CopyCopyGoTests/TargetLanguageTests.swift`
- Test: `CopyCopyGoTests/SourceLanguageDetectorTests.swift`
- Test: `CopyCopyGoTests/EngineURLTests.swift`

**Interfaces:**

- Consumes: nothing.
- Produces:
  - `enum Engine: String, CaseIterable, Identifiable, Sendable { case google, deepL, macOS }` with `var title: String` ("Google", "DeepL", "macOS"). Raw values are stored in `UserDefaults`.
  - `enum TargetLanguage: String, CaseIterable, Identifiable, Sendable` with cases `arabic, chineseSimplified, chineseTraditional, dutch, english, french, german, indonesian, italian, japanese, korean, polish, portuguese, russian, spanish, turkish, ukrainian`, and:
    - `var name: String`
    - `var googleCode: String`, `var deepLCode: String` (lowercase)
    - `var appleLanguage: Locale.Language`
    - `static func matching(_ language: Locale.Language) -> TargetLanguage?`
    - `static func systemDefault(preferredLanguages: [String] = Locale.preferredLanguages) -> TargetLanguage`
  - `enum SourceLanguageDetector { static func detect(_ text: String) -> Locale.Language? }`
  - `enum EngineURL`:
    - `static let maxTextLength = 5_000`
    - `static let deepLAcceptsAutoSource: Bool`
    - `static func google(text: String, target: TargetLanguage) -> URL`
    - `static func deepL(text: String, target: TargetLanguage) -> URL`
    - `static func encode(_ text: String) -> String`
  - A buildable XcodeGen project with app target `CopyCopyGo` and unit test target `CopyCopyGoTests`.

## Background

The spec leaves one open item: does DeepL accept `auto` as the source in its
URL fragment? This step checks it with the user first and stores the answer in
`EngineURL.deepLAcceptsAutoSource`. When it is `false`, `EngineURL.deepL` uses
the language detected by `NLLanguageRecognizer` as the source, and falls back
to `auto` when detection fails. Callers never need to know.

The language list holds languages that are both DeepL target languages and
Apple Translation languages. The engine codes below are best guesses and get
checked against the live sites in Action 4.

## Actions

- [ ] **Action 1: Check XcodeGen is installed**

Run: `which xcodegen`
Expected: a path. If it prints `xcodegen not found`, ask the user before
running `brew install xcodegen`.

- [ ] **Action 2: Write the project scaffold**

`project.yml`:

```yaml
name: CopyCopyGo
options:
  bundleIdPrefix: net.andregil
  deploymentTarget:
    macOS: "26.0"
settings:
  base:
    SWIFT_VERSION: "6.0"
    CODE_SIGN_IDENTITY: "-"
    CODE_SIGN_STYLE: Manual
    GENERATE_INFOPLIST_FILE: YES
targets:
  CopyCopyGo:
    type: application
    platform: macOS
    sources:
      - CopyCopyGo
    settings:
      base:
        PRODUCT_NAME: CopyCopyGo
        PRODUCT_BUNDLE_IDENTIFIER: net.andregil.CopyCopyGo
        INFOPLIST_KEY_LSUIElement: YES
        INFOPLIST_KEY_CFBundleDisplayName: Copy Copy Go
        MARKETING_VERSION: "1.0"
        CURRENT_PROJECT_VERSION: "1"
  CopyCopyGoTests:
    type: bundle.unit-test
    platform: macOS
    sources:
      - CopyCopyGoTests
    dependencies:
      - target: CopyCopyGo
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: net.andregil.CopyCopyGoTests
schemes:
  CopyCopyGo:
    build:
      targets:
        CopyCopyGo: all
        CopyCopyGoTests: [test]
    test:
      targets:
        - CopyCopyGoTests
```

`.gitignore`:

```
CopyCopyGo.xcodeproj/
build/
.DS_Store
```

`CopyCopyGo/App/main.swift`:

```swift
import AppKit

let app = NSApplication.shared
let appDelegate = AppDelegate()
app.delegate = appDelegate
app.run()
```

`CopyCopyGo/App/AppDelegate.swift`:

```swift
import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {}
```

- [ ] **Action 3: Check which languages Apple Translation supports**

Write `/tmp/apple-languages.swift`:

```swift
import Translation

let languages = await LanguageAvailability().supportedLanguages
for language in languages.sorted(by: { $0.maximalIdentifier < $1.maximalIdentifier }) {
    print(language.maximalIdentifier)
}
```

Run: `swift /tmp/apple-languages.swift`

Expected: the list contains an entry for each of these: `ar`, `zh-Hans`,
`zh-Hant`, `nl`, `en`, `fr`, `de`, `id`, `it`, `ja`, `ko`, `pl`, `pt`, `ru`,
`es`, `tr`, `uk`. If one is missing, drop that language from every table and
test in this step. If the list contains extra languages that DeepL also
supports as targets (for example Thai, Vietnamese, Hebrew, Danish), tell the
user and ask whether to add them. Do not add them without a yes.

- [ ] **Action 4: Check the DeepL `auto` source and the engine codes with the user**

Open these in the default browser, one command each:

```bash
open "https://www.deepl.com/translator#auto/de/Good%20morning%2C%20how%20are%20you%20today%3F"
open "https://www.deepl.com/translator#auto/en-us/Guten%20Morgen"
open "https://www.deepl.com/translator#auto/zh-hans/Good%20morning"
open "https://www.deepl.com/translator#auto/pt-br/Good%20morning"
open "https://translate.google.com/?sl=auto&tl=zh-tw&text=Good%20morning&op=translate"
```

Then ask the user (AskUserQuestion), one question per item:

1. DeepL tab 1: does it show the German translation with the source detected as English?
2. DeepL tabs 2 to 4: does each target selector show English (US), Chinese (simplified), and Portuguese (Brazilian)?
3. Google tab: is the target Chinese (Traditional)?

Record the answers:

- If 1 is yes, `deepLAcceptsAutoSource` is `true`. If no, it is `false`.
- If 2 or 3 is no for a code, ask the user what code the site shows in its
  URL after picking that language by hand, and use that code in
  `TargetLanguage` instead of the one in Action 7.

- [ ] **Action 5: Write the failing `TargetLanguage` tests**

`CopyCopyGoTests/TargetLanguageTests.swift`:

```swift
import XCTest
@testable import CopyCopyGo

final class TargetLanguageTests: XCTestCase {
    func testMatchesByLanguageCodeIgnoringRegion() {
        XCTAssertEqual(TargetLanguage.matching(Locale.Language(identifier: "en-GB")), .english)
        XCTAssertEqual(TargetLanguage.matching(Locale.Language(identifier: "pt-PT")), .portuguese)
        XCTAssertEqual(TargetLanguage.matching(Locale.Language(identifier: "de")), .german)
    }

    func testMatchesChineseByScriptThenRegion() {
        XCTAssertEqual(TargetLanguage.matching(Locale.Language(identifier: "zh-Hans-CN")), .chineseSimplified)
        XCTAssertEqual(TargetLanguage.matching(Locale.Language(identifier: "zh-Hant-TW")), .chineseTraditional)
        XCTAssertEqual(TargetLanguage.matching(Locale.Language(identifier: "zh-TW")), .chineseTraditional)
        XCTAssertEqual(TargetLanguage.matching(Locale.Language(identifier: "zh-HK")), .chineseTraditional)
        XCTAssertEqual(TargetLanguage.matching(Locale.Language(identifier: "zh")), .chineseSimplified)
    }

    func testDoesNotMatchUnlistedLanguage() {
        XCTAssertNil(TargetLanguage.matching(Locale.Language(identifier: "is")))
    }

    func testSystemDefaultUsesFirstPreferredLanguage() {
        XCTAssertEqual(TargetLanguage.systemDefault(preferredLanguages: ["fr-FR", "de-DE"]), .french)
    }

    func testSystemDefaultFallsBackToEnglish() {
        XCTAssertEqual(TargetLanguage.systemDefault(preferredLanguages: ["is-IS"]), .english)
        XCTAssertEqual(TargetLanguage.systemDefault(preferredLanguages: []), .english)
    }

    func testEngineCodesAreLowercase() {
        for language in TargetLanguage.allCases {
            XCTAssertEqual(language.googleCode, language.googleCode.lowercased())
            XCTAssertEqual(language.deepLCode, language.deepLCode.lowercased())
        }
    }
}
```

- [ ] **Action 6: Generate, build, and confirm the tests fail**

Run: `xcodegen generate`
Expected: `Created project at /Users/gil/dev/copy-copy-go/CopyCopyGo.xcodeproj`

Run the build command from the overview.
Expected: exit 0 (the app target builds; tests are not built by `build`).

Run the test command from the overview with `-only-testing:CopyCopyGoTests/TargetLanguageTests`.
Expected: FAIL with `cannot find 'TargetLanguage' in scope`.

- [ ] **Action 7: Implement `Engine` and `TargetLanguage`**

`CopyCopyGo/Translation/Engine.swift`:

```swift
enum Engine: String, CaseIterable, Identifiable, Sendable {
    case google
    case deepL
    case macOS

    var id: Self { self }

    var title: String {
        switch self {
        case .google: "Google"
        case .deepL: "DeepL"
        case .macOS: "macOS"
        }
    }
}
```

`CopyCopyGo/Translation/TargetLanguage.swift` (adjust codes per Action 4,
drop languages per Action 3):

```swift
import Foundation

enum TargetLanguage: String, CaseIterable, Identifiable, Sendable {
    case arabic
    case chineseSimplified
    case chineseTraditional
    case dutch
    case english
    case french
    case german
    case indonesian
    case italian
    case japanese
    case korean
    case polish
    case portuguese
    case russian
    case spanish
    case turkish
    case ukrainian

    var id: Self { self }

    var name: String {
        switch self {
        case .arabic: "Arabic"
        case .chineseSimplified: "Chinese (Simplified)"
        case .chineseTraditional: "Chinese (Traditional)"
        case .dutch: "Dutch"
        case .english: "English"
        case .french: "French"
        case .german: "German"
        case .indonesian: "Indonesian"
        case .italian: "Italian"
        case .japanese: "Japanese"
        case .korean: "Korean"
        case .polish: "Polish"
        case .portuguese: "Portuguese"
        case .russian: "Russian"
        case .spanish: "Spanish"
        case .turkish: "Turkish"
        case .ukrainian: "Ukrainian"
        }
    }

    var googleCode: String {
        switch self {
        case .arabic: "ar"
        case .chineseSimplified: "zh-cn"
        case .chineseTraditional: "zh-tw"
        case .dutch: "nl"
        case .english: "en"
        case .french: "fr"
        case .german: "de"
        case .indonesian: "id"
        case .italian: "it"
        case .japanese: "ja"
        case .korean: "ko"
        case .polish: "pl"
        case .portuguese: "pt"
        case .russian: "ru"
        case .spanish: "es"
        case .turkish: "tr"
        case .ukrainian: "uk"
        }
    }

    var deepLCode: String {
        switch self {
        case .arabic: "ar"
        case .chineseSimplified: "zh-hans"
        case .chineseTraditional: "zh-hant"
        case .dutch: "nl"
        case .english: "en-us"
        case .french: "fr"
        case .german: "de"
        case .indonesian: "id"
        case .italian: "it"
        case .japanese: "ja"
        case .korean: "ko"
        case .polish: "pl"
        case .portuguese: "pt-br"
        case .russian: "ru"
        case .spanish: "es"
        case .turkish: "tr"
        case .ukrainian: "uk"
        }
    }

    var appleLanguage: Locale.Language {
        Locale.Language(identifier: appleIdentifier)
    }

    private var appleIdentifier: String {
        switch self {
        case .arabic: "ar"
        case .chineseSimplified: "zh-Hans"
        case .chineseTraditional: "zh-Hant"
        case .dutch: "nl"
        case .english: "en"
        case .french: "fr"
        case .german: "de"
        case .indonesian: "id"
        case .italian: "it"
        case .japanese: "ja"
        case .korean: "ko"
        case .polish: "pl"
        case .portuguese: "pt-BR"
        case .russian: "ru"
        case .spanish: "es"
        case .turkish: "tr"
        case .ukrainian: "uk"
        }
    }

    static func matching(_ language: Locale.Language) -> TargetLanguage? {
        guard let code = language.languageCode?.identifier else { return nil }
        if code == "zh" {
            return isTraditionalChinese(language) ? .chineseTraditional : .chineseSimplified
        }
        return allCases.first { $0.appleLanguage.languageCode?.identifier == code }
    }

    static func systemDefault(preferredLanguages: [String] = Locale.preferredLanguages) -> TargetLanguage {
        preferredLanguages.first.flatMap { matching(Locale.Language(identifier: $0)) } ?? .english
    }

    private static func isTraditionalChinese(_ language: Locale.Language) -> Bool {
        if let script = language.script {
            return script == .hanTraditional
        }
        return ["TW", "HK", "MO"].contains(language.region?.identifier)
    }
}
```

- [ ] **Action 8: Run the tests and make sure they pass**

Run: `xcodegen generate`, then the test command with `-only-testing:CopyCopyGoTests/TargetLanguageTests`.
Expected: PASS, exit 0, no warnings.

- [ ] **Action 9: Commit**

```bash
git add project.yml .gitignore CopyCopyGo/App/main.swift CopyCopyGo/App/AppDelegate.swift CopyCopyGo/Translation/Engine.swift CopyCopyGo/Translation/TargetLanguage.swift CopyCopyGoTests/TargetLanguageTests.swift
git commit -m "feat: add XcodeGen project and target language list"
```

- [ ] **Action 10: Write the failing `SourceLanguageDetector` tests**

`CopyCopyGoTests/SourceLanguageDetectorTests.swift`:

```swift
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
```

Run: `xcodegen generate`, then the test command with `-only-testing:CopyCopyGoTests/SourceLanguageDetectorTests`.
Expected: FAIL with `cannot find 'SourceLanguageDetector' in scope`.

- [ ] **Action 11: Implement `SourceLanguageDetector`**

`CopyCopyGo/Translation/SourceLanguageDetector.swift`:

```swift
import Foundation
import NaturalLanguage

enum SourceLanguageDetector {
    static func detect(_ text: String) -> Locale.Language? {
        guard let language = NLLanguageRecognizer.dominantLanguage(for: text),
              language != .undetermined
        else { return nil }
        return Locale.Language(identifier: language.rawValue)
    }
}
```

Run: `xcodegen generate`, then the test command with `-only-testing:CopyCopyGoTests/SourceLanguageDetectorTests`.
Expected: PASS. If only `testReturnsNilWhenThereIsNoLanguage` fails because
`NLLanguageRecognizer` guesses a language for `"12345"`, change that input to
`""` and rerun.

- [ ] **Action 12: Write the failing `EngineURL` tests**

`CopyCopyGoTests/EngineURLTests.swift`:

```swift
import XCTest
@testable import CopyCopyGo

final class EngineURLTests: XCTestCase {
    private let specialText = "a?b&c#d/e\nf 😀"
    private let encodedSpecialText = "a%3Fb%26c%23d%2Fe%0Af%20%F0%9F%98%80"
    private let englishSentence = "Good morning, how are you today?"
    private let encodedEnglishSentence = "Good%20morning%2C%20how%20are%20you%20today%3F"

    private var expectedDeepLSourceForEnglish: String {
        EngineURL.deepLAcceptsAutoSource ? "auto" : "en"
    }

    func testGoogleURL() {
        XCTAssertEqual(
            EngineURL.google(text: "Hello", target: .german).absoluteString,
            "https://translate.google.com/?sl=auto&tl=de&text=Hello&op=translate"
        )
    }

    func testGoogleURLUsesGoogleLanguageCode() {
        XCTAssertEqual(
            EngineURL.google(text: "Hello", target: .chineseTraditional).absoluteString,
            "https://translate.google.com/?sl=auto&tl=\(TargetLanguage.chineseTraditional.googleCode)&text=Hello&op=translate"
        )
    }

    func testDeepLURL() {
        XCTAssertEqual(
            EngineURL.deepL(text: englishSentence, target: .japanese).absoluteString,
            "https://www.deepl.com/translator#\(expectedDeepLSourceForEnglish)/ja/\(encodedEnglishSentence)"
        )
    }

    func testDeepLURLUsesDeepLLanguageCode() {
        XCTAssertEqual(
            EngineURL.deepL(text: englishSentence, target: .portuguese).absoluteString,
            "https://www.deepl.com/translator#\(expectedDeepLSourceForEnglish)/\(TargetLanguage.portuguese.deepLCode)/\(encodedEnglishSentence)"
        )
    }

    func testDeepLFallsBackToAutoWhenNoLanguageIsDetected() {
        XCTAssertEqual(
            EngineURL.deepL(text: "12345", target: .german).absoluteString,
            "https://www.deepl.com/translator#auto/de/12345"
        )
    }

    func testEncodesSpecialCharacters() {
        XCTAssertEqual(EngineURL.encode(specialText), encodedSpecialText)
    }

    func testSpecialCharactersSurviveInGoogleURL() {
        let url = EngineURL.google(text: specialText, target: .french)
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        XCTAssertEqual(components?.queryItems?.first { $0.name == "text" }?.value, specialText)
        XCTAssertEqual(components?.queryItems?.first { $0.name == "op" }?.value, "translate")
        XCTAssertNil(components?.fragment)
    }

    func testSpecialCharactersSurviveInDeepLURL() {
        let url = EngineURL.deepL(text: specialText, target: .french)
        XCTAssertTrue(url.absoluteString.hasSuffix("/fr/\(encodedSpecialText)"))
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
```

`testDeepLFallsBackToAutoWhenNoLanguageIsDetected` relies on `"12345"` not
being detected. If you changed that input to `""` in Action 11, use a
whitespace-free input that the detector returns `nil` for here too, and adjust
the expected URL.

Run: `xcodegen generate`, then the test command with `-only-testing:CopyCopyGoTests/EngineURLTests`.
Expected: FAIL with `cannot find 'EngineURL' in scope`.

- [ ] **Action 13: Implement `EngineURL`**

`CopyCopyGo/Translation/EngineURL.swift`. Set `deepLAcceptsAutoSource` to the
answer from Action 4.

```swift
import Foundation

enum EngineURL {
    static let maxTextLength = 5_000
    static let deepLAcceptsAutoSource = true

    static func google(text: String, target: TargetLanguage) -> URL {
        URL(string: "https://translate.google.com/?sl=auto&tl=\(target.googleCode)&text=\(encode(text))&op=translate")!
    }

    static func deepL(text: String, target: TargetLanguage) -> URL {
        URL(string: "https://www.deepl.com/translator#\(deepLSource(for: text))/\(target.deepLCode)/\(encode(text))")!
    }

    static func encode(_ text: String) -> String {
        String(text.prefix(maxTextLength)).addingPercentEncoding(withAllowedCharacters: .urlUnreserved)!
    }

    private static func deepLSource(for text: String) -> String {
        guard !deepLAcceptsAutoSource else { return "auto" }
        return SourceLanguageDetector.detect(text)?.languageCode?.identifier ?? "auto"
    }
}

private extension CharacterSet {
    static let urlUnreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
}
```

- [ ] **Action 14: Run all tests and make sure they pass**

Run: `xcodegen generate`, then the full test command from the overview.
Expected: PASS, exit 0, no warnings.

- [ ] **Action 15: Commit**

```bash
git add CopyCopyGo/Translation/SourceLanguageDetector.swift CopyCopyGo/Translation/EngineURL.swift CopyCopyGoTests/SourceLanguageDetectorTests.swift CopyCopyGoTests/EngineURLTests.swift
git commit -m "feat: build Google and DeepL translator URLs"
```

## Wrap-Up

- [ ] Check this step off in the Steps list of `step-000-overview.md`
- [ ] Only if something could not be finished: record it in
      `step-999-leftovers.md` per the overview's Leftovers Protocol
- [ ] Commit the check-off (and any leftovers entry), per the overview's Workflow section
