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

> **Revised 2026-11-16 with user approval:** the target list now holds every
> language Google or DeepL can translate into. A tab is hidden when its engine
> can't translate into the chosen target. DeepL does not accept `auto` as the
> source.

**Depends on:** none

**Files:**

- Create: `project.yml`
- Create: `.gitignore`
- Create: `CopyCopyGo/App/main.swift`
- Create: `CopyCopyGo/App/AppDelegate.swift` (empty shell, replaced in step 5)
- Create: `CopyCopyGo/Translation/Engine.swift`
- Create: `CopyCopyGo/Translation/TargetLanguage.swift`
- Create: `CopyCopyGo/Translation/TargetLanguageList.swift` (copy of `step-001-language-table.swift` in this directory)
- Create: `CopyCopyGo/Translation/SourceLanguageDetector.swift`
- Create: `CopyCopyGo/Translation/EngineURL.swift`
- Test: `CopyCopyGoTests/TargetLanguageTests.swift`
- Test: `CopyCopyGoTests/SourceLanguageDetectorTests.swift`
- Test: `CopyCopyGoTests/EngineURLTests.swift`

**Interfaces:**

- Consumes: nothing.
- Produces:
  - `enum Engine: String, CaseIterable, Identifiable, Sendable { case google, deepL, macOS }` with `var title: String` ("Google", "DeepL", "macOS"). Raw values are stored in `UserDefaults`.
  - `struct TargetLanguage: Hashable, Identifiable, Sendable`:
    - `let id: String` (a BCP 47 tag such as `de`, `en-GB`, `zh-Hant`; stored in `UserDefaults`)
    - `let name: String`, `let googleCode: String?`, `let deepLCode: String?`
    - `var appleLanguage: Locale.Language?`
    - `var engines: [Engine]` (engines that can translate into it, in `Engine.allCases` order; never empty)
    - `func supports(_ engine: Engine) -> Bool`
    - `init?(id: String)` (looks up `all`)
    - `static let all: [TargetLanguage]` (253 entries, sorted by name)
    - `static let english: TargetLanguage` (`en-US`)
    - `static func matching(_ language: Locale.Language) -> TargetLanguage?`
    - `static func systemDefault(preferredLanguages: [String] = Locale.preferredLanguages) -> TargetLanguage`
  - `enum SourceLanguageDetector { static func detect(_ text: String) -> Locale.Language? }`
  - `enum EngineURL`:
    - `static let maxTextLength = 5_000`
    - `static func google(text: String, target: TargetLanguage) -> URL?` (`nil` when Google lacks the target)
    - `static func deepL(text: String, target: TargetLanguage) -> URL?` (`nil` when DeepL lacks the target)
    - `static func encode(_ text: String) -> String`
  - A buildable XcodeGen project with app target `CopyCopyGo` and unit test target `CopyCopyGoTests`.

## Background

The language table was built from three lists dumped on 2026-11-16:

- Google's target dropdown (249 languages).
- DeepL's target dropdown (115 entries). All but Aragonese are also on Google.
- Apple's `LanguageAvailability().supportedLanguages`.

Rules used to build it:

- Same language, different codes: one entry. Examples: Hebrew is `iw` on Google
  and `he` on DeepL. Norwegian is `no` and `nb`, Javanese `jw` and `jv`, Kurdish
  (Kurmanji) `ku` and `kmr`, Dari `fa-AF` and `prs`, Filipino `tl` on both.
- Regional variants (English UK, German Switzerland, Spanish Latin America and
  others) are their own entries. An engine without that exact variant uses the
  base language. Example: English (UK) uses `en` on Google.
- Script variants (Malay Jawi, Punjabi Shahmukhi and others) get no fallback.
  A base language in another script would give the wrong output.
- Google codes keep Google's exact case (`zh-TW`, `pt-PT`, `mni-Mtei`).
- DeepL codes are DeepL's list codes in lowercase (`en-gb`, `zh-hant`,
  `de-de`). Checked by hand: the lowercase codes work in the URL. The
  mixed-case URLs showed nothing, but they were only tried with `auto` as the
  source.

DeepL check results (by hand, 2026-11-16):

- `#auto/<target>/<text>` shows nothing. `#en/de/<text>` works.
- A wrong source is fine. DeepL detects the real one and fixes it.
- So `EngineURL.deepL` uses the source detected by `NLLanguageRecognizer`, and
  falls back to `en` when detection fails.

## Actions

- [x] **Action 1: Check XcodeGen is installed**

Run: `which xcodegen`
Expected: a path. If it prints `xcodegen not found`, ask the user before
running `brew install xcodegen`.

- [x] **Action 2: Write the project scaffold**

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

- [x] **Action 3: Check which languages Apple Translation supports**

Done. Apple supports: `ar`, `da`, `de` (AT, CH, DE), `en` (many regions incl.
GB, US), `es` (CL, ES, MX, US), `fi`, `fr` (BE, CA, CH, FR), `he`, `hi`, `id`,
`it`, `ja`, `ko`, `ms`, `nb`, `nl`, `pl`, `pt` (BR, PT), `ru`, `sv`, `th`, `tr`,
`uk`, `vi`, `zh-Hans`, `zh-Hant`. These are the `apple:` values in the table.

- [x] **Action 4: Check the DeepL source and the engine codes with the user**

Done. See "DeepL check results" above. Google `tl=zh-TW` and `tl=pt-PT` work.

- [x] **Action 5: Write the failing `TargetLanguage` tests**

`CopyCopyGoTests/TargetLanguageTests.swift`:

```swift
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
```

- [x] **Action 6: Generate, build, and confirm the tests fail**

Run: `xcodegen generate`
Expected: `Created project at /Users/gil/dev/copy-copy-go/CopyCopyGo.xcodeproj`

Run the build command from the overview.
Expected: exit 0 (the app target builds; tests are not built by `build`).

Run the test command from the overview with `-only-testing:CopyCopyGoTests/TargetLanguageTests`.
Expected: FAIL with `cannot find 'TargetLanguage' in scope`.

- [x] **Action 7: Implement `Engine` and `TargetLanguage`**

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

`CopyCopyGo/Translation/TargetLanguageList.swift`: copy
`step-001-language-table.swift` from this directory, unchanged.

`CopyCopyGo/Translation/TargetLanguage.swift`:

```swift
import Foundation

struct TargetLanguage: Hashable, Identifiable, Sendable {
    static let english = TargetLanguage(id: "en-US")!

    let id: String
    let name: String
    let googleCode: String?
    let deepLCode: String?
    private let appleIdentifier: String?

    init(_ id: String, _ name: String, google: String? = nil, deepL: String? = nil, apple: String? = nil) {
        self.id = id
        self.name = name
        googleCode = google
        deepLCode = deepL
        appleIdentifier = apple
    }

    init?(id: String) {
        guard let language = Self.all.first(where: { $0.id == id }) else { return nil }
        self = language
    }

    var appleLanguage: Locale.Language? {
        appleIdentifier.map(Locale.Language.init(identifier:))
    }

    var engines: [Engine] {
        Engine.allCases.filter(supports)
    }

    func supports(_ engine: Engine) -> Bool {
        switch engine {
        case .google: googleCode != nil
        case .deepL: deepLCode != nil
        case .macOS: appleIdentifier != nil
        }
    }

    static func matching(_ language: Locale.Language) -> TargetLanguage? {
        let wanted = language.maximal
        guard let languageCode = wanted.languageCode else { return nil }

        let sameLanguage = all.filter { $0.locale.languageCode == languageCode }
        let sameScript = sameLanguage.filter { $0.locale.script == wanted.script }
        let candidates = sameScript.isEmpty ? sameLanguage : sameScript
        let defaultRegion = Locale.Language(languageCode: languageCode, script: nil, region: nil).maximal.region

        return candidates.first { $0.locale.region == wanted.region }
            ?? candidates.first { $0.locale.region == .latinAmerica && wanted.region?.continent == .americas }
            ?? candidates.first { $0.locale.region == defaultRegion }
            ?? candidates.first
    }

    static func systemDefault(preferredLanguages: [String] = Locale.preferredLanguages) -> TargetLanguage {
        preferredLanguages.first.flatMap { matching(Locale.Language(identifier: $0)) } ?? .english
    }

    private var locale: Locale.Language {
        Locale.Language(identifier: id).maximal
    }
}

private extension Locale.Language {
    var maximal: Locale.Language {
        Locale.Language(identifier: maximalIdentifier)
    }
}

private extension Locale.Region {
    static let latinAmerica = Locale.Region("419")
    static let americas = Locale.Region("019")
}
```

- [x] **Action 8: Run the tests and make sure they pass**

Run: `xcodegen generate`, then the test command with `-only-testing:CopyCopyGoTests/TargetLanguageTests`.
Expected: PASS, exit 0, no warnings.

If a match test fails, print `Locale.Language(identifier: "<input>").maximalIdentifier`
in a scratch script to see how the system expands it, fix `matching`, and rerun.
Do not change the expected values without asking the user.

- [x] **Action 9: Commit**

```bash
git add project.yml .gitignore CopyCopyGo/App/main.swift CopyCopyGo/App/AppDelegate.swift CopyCopyGo/Translation/Engine.swift CopyCopyGo/Translation/TargetLanguage.swift CopyCopyGo/Translation/TargetLanguageList.swift CopyCopyGoTests/TargetLanguageTests.swift docs/
git commit -m "feat: add XcodeGen project and target language list"
```

`docs/` is staged here because the plan and spec were revised in this step.

- [x] **Action 10: Write the failing `SourceLanguageDetector` tests**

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

- [x] **Action 11: Implement `SourceLanguageDetector`**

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

- [x] **Action 12: Write the failing `EngineURL` tests**

`CopyCopyGoTests/EngineURLTests.swift`:

```swift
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
```

`testDeepLFallsBackToEnglishWhenNoLanguageIsDetected` relies on `"12345"` not
being detected. If you changed that input to `""` in Action 11, use a
whitespace-free input that the detector returns `nil` for here too, and adjust
the expected URL.

Run: `xcodegen generate`, then the test command with `-only-testing:CopyCopyGoTests/EngineURLTests`.
Expected: FAIL with `cannot find 'EngineURL' in scope`.

- [x] **Action 13: Implement `EngineURL`**

`CopyCopyGo/Translation/EngineURL.swift`:

```swift
import Foundation

enum EngineURL {
    static let maxTextLength = 5_000

    static func google(text: String, target: TargetLanguage) -> URL? {
        guard let code = target.googleCode else { return nil }
        return URL(string: "https://translate.google.com/?sl=auto&tl=\(code)&text=\(encode(text))&op=translate")
    }

    static func deepL(text: String, target: TargetLanguage) -> URL? {
        guard let code = target.deepLCode else { return nil }
        return URL(string: "https://www.deepl.com/translator#\(deepLSource(for: text))/\(code)/\(encode(text))")
    }

    static func encode(_ text: String) -> String {
        String(text.prefix(maxTextLength)).addingPercentEncoding(withAllowedCharacters: .urlUnreserved)!
    }

    // DeepL shows nothing for `auto` in the fragment, but it corrects a wrong source on its own.
    private static func deepLSource(for text: String) -> String {
        SourceLanguageDetector.detect(text)?.languageCode?.identifier ?? "en"
    }
}

private extension CharacterSet {
    static let urlUnreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
}
```

- [x] **Action 14: Run all tests and make sure they pass**

Run: `xcodegen generate`, then the full test command from the overview.
Expected: PASS, exit 0, no warnings.

- [x] **Action 15: Commit**

```bash
git add CopyCopyGo/Translation/SourceLanguageDetector.swift CopyCopyGo/Translation/EngineURL.swift CopyCopyGoTests/SourceLanguageDetectorTests.swift CopyCopyGoTests/EngineURLTests.swift
git commit -m "feat: build Google and DeepL translator URLs"
```

## Wrap-Up

- [x] Check this step off in the Steps list of `step-000-overview.md`
- [ ] Only if something could not be finished: record it in
      `step-999-leftovers.md` per the overview's Leftovers Protocol
- [x] Commit the check-off (and any leftovers entry), per the overview's Workflow section
