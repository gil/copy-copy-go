# Step 3: Settings and Translation Store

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

- Create: `CopyCopyGo/Translation/Settings.swift`
- Create: `CopyCopyGo/Translation/TranslationStore.swift`
- Test: `CopyCopyGoTests/TemporaryDefaults.swift`
- Test: `CopyCopyGoTests/SettingsTests.swift`
- Test: `CopyCopyGoTests/TranslationStoreTests.swift`

**Interfaces:**

- Consumes (from step 1, in `CopyCopyGo/Translation/`):
  - `enum Engine: String, CaseIterable, Identifiable, Sendable { case google, deepL, macOS }`
  - `enum TargetLanguage: String, CaseIterable, Identifiable, Sendable` with cases including `english`, `french`, `german`, `japanese`, and
    `static func systemDefault(preferredLanguages: [String] = Locale.preferredLanguages) -> TargetLanguage`
    (first preferred language if it is in the list, otherwise `.english`).
- Produces:
  - `@MainActor @Observable final class Settings` with
    `init(defaults: UserDefaults = .standard, preferredLanguages: [String] = Locale.preferredLanguages)`,
    `var preferredEngine: Engine` (default `.google`), and
    `var targetLanguage: TargetLanguage` (default `TargetLanguage.systemDefault(...)`).
    Every write is saved to `defaults` at once.
  - `@MainActor @Observable final class TranslationStore` with
    `init(settings: Settings)`,
    `private(set) var text: String?`,
    `var activeEngine: Engine`,
    `private(set) var loadedEngines: Set<Engine>`,
    `private(set) var generation: Int`, and
    `func receive(text: String)`.

## Behaviour (from the spec)

- On a new text: the text becomes the current text, the active tab is set to
  the preferred engine, and all previously loaded tabs are discarded.
- Only the active tab loads. Other tabs load the first time they are selected
  for the current text. A loaded tab stays loaded until a new text arrives.
- Reopening the popover from the icon does not touch the store, so text,
  active tab and loaded tabs stay as they were.
- `generation` goes up by one on every `receive(text:)`. Views use it as their
  identity so that a new text, even the same string again, rebuilds the tabs.

`Settings` shadows SwiftUI's `Settings` scene type inside this module. That is
fine: names in the current module win over imported ones.

## Actions

- [ ] **Action 1: Write the test helper and the failing `Settings` tests**

`CopyCopyGoTests/TemporaryDefaults.swift`:

```swift
import XCTest

extension XCTestCase {
    func makeTemporaryDefaults() -> UserDefaults {
        let suiteName = "CopyCopyGoTests.\(UUID().uuidString)"
        addTeardownBlock {
            UserDefaults.standard.removePersistentDomain(forName: suiteName)
        }
        return UserDefaults(suiteName: suiteName)!
    }
}
```

`CopyCopyGoTests/SettingsTests.swift`:

```swift
import XCTest
@testable import CopyCopyGo

final class SettingsTests: XCTestCase {
    @MainActor
    func testDefaultsToGoogleAndSystemLanguage() {
        let settings = Settings(defaults: makeTemporaryDefaults(), preferredLanguages: ["fr-FR"])
        XCTAssertEqual(settings.preferredEngine, .google)
        XCTAssertEqual(settings.targetLanguage, .french)
    }

    @MainActor
    func testDefaultsToEnglishWhenSystemLanguageIsNotListed() {
        let settings = Settings(defaults: makeTemporaryDefaults(), preferredLanguages: ["is-IS"])
        XCTAssertEqual(settings.targetLanguage, .english)
    }

    @MainActor
    func testSavesAndLoads() {
        let defaults = makeTemporaryDefaults()
        let settings = Settings(defaults: defaults, preferredLanguages: ["fr-FR"])
        settings.preferredEngine = .deepL
        settings.targetLanguage = .japanese

        let reloaded = Settings(defaults: defaults, preferredLanguages: ["fr-FR"])
        XCTAssertEqual(reloaded.preferredEngine, .deepL)
        XCTAssertEqual(reloaded.targetLanguage, .japanese)
    }

    @MainActor
    func testIgnoresUnknownStoredValues() {
        let defaults = makeTemporaryDefaults()
        defaults.set("bing", forKey: "preferredEngine")
        defaults.set("klingon", forKey: "targetLanguage")

        let settings = Settings(defaults: defaults, preferredLanguages: ["de-DE"])
        XCTAssertEqual(settings.preferredEngine, .google)
        XCTAssertEqual(settings.targetLanguage, .german)
    }
}
```

- [ ] **Action 2: Run the tests to make sure they fail**

Run: `xcodegen generate`, then the test command from the overview with `-only-testing:CopyCopyGoTests/SettingsTests`.
Expected: FAIL with `cannot find 'Settings' in scope` (or an error that `Settings` has no initializer `init(defaults:preferredLanguages:)`).

- [ ] **Action 3: Implement `Settings`**

`CopyCopyGo/Translation/Settings.swift`:

```swift
import Foundation
import Observation

@MainActor
@Observable
final class Settings {
    private enum Key {
        static let preferredEngine = "preferredEngine"
        static let targetLanguage = "targetLanguage"
    }

    @ObservationIgnored private let defaults: UserDefaults

    var preferredEngine: Engine {
        didSet { defaults.set(preferredEngine.rawValue, forKey: Key.preferredEngine) }
    }

    var targetLanguage: TargetLanguage {
        didSet { defaults.set(targetLanguage.rawValue, forKey: Key.targetLanguage) }
    }

    init(defaults: UserDefaults = .standard, preferredLanguages: [String] = Locale.preferredLanguages) {
        self.defaults = defaults
        preferredEngine = defaults.string(forKey: Key.preferredEngine).flatMap(Engine.init(rawValue:)) ?? .google
        targetLanguage = defaults.string(forKey: Key.targetLanguage).flatMap(TargetLanguage.init(rawValue:))
            ?? .systemDefault(preferredLanguages: preferredLanguages)
    }
}
```

- [ ] **Action 4: Run the tests and make sure they pass**

Run: the test command with `-only-testing:CopyCopyGoTests/SettingsTests`.
Expected: PASS, exit 0, no warnings.

- [ ] **Action 5: Commit**

```bash
git add CopyCopyGo/Translation/Settings.swift CopyCopyGoTests/TemporaryDefaults.swift CopyCopyGoTests/SettingsTests.swift
git commit -m "feat: store preferred engine and target language"
```

- [ ] **Action 6: Write the failing `TranslationStore` tests**

`CopyCopyGoTests/TranslationStoreTests.swift`:

```swift
import XCTest
@testable import CopyCopyGo

final class TranslationStoreTests: XCTestCase {
    @MainActor
    private func makeSettings(preferredEngine: Engine = .google) -> Settings {
        let settings = Settings(defaults: makeTemporaryDefaults(), preferredLanguages: ["en-US"])
        settings.preferredEngine = preferredEngine
        return settings
    }

    @MainActor
    func testStartsEmptyOnPreferredEngine() {
        let store = TranslationStore(settings: makeSettings(preferredEngine: .deepL))
        XCTAssertNil(store.text)
        XCTAssertEqual(store.activeEngine, .deepL)
        XCTAssertEqual(store.loadedEngines, [])
        XCTAssertEqual(store.generation, 0)
    }

    @MainActor
    func testReceiveSetsTextAndLoadsOnlyPreferredEngine() {
        let store = TranslationStore(settings: makeSettings(preferredEngine: .macOS))
        store.receive(text: "Hello")
        XCTAssertEqual(store.text, "Hello")
        XCTAssertEqual(store.activeEngine, .macOS)
        XCTAssertEqual(store.loadedEngines, [.macOS])
        XCTAssertEqual(store.generation, 1)
    }

    @MainActor
    func testSelectingATabLoadsIt() {
        let store = TranslationStore(settings: makeSettings())
        store.receive(text: "Hello")
        store.activeEngine = .deepL
        XCTAssertEqual(store.loadedEngines, [.google, .deepL])
    }

    @MainActor
    func testSwitchingTabsKeepsTextLoadedTabsAndGeneration() {
        let store = TranslationStore(settings: makeSettings())
        store.receive(text: "Hello")
        store.activeEngine = .deepL
        store.activeEngine = .google
        XCTAssertEqual(store.text, "Hello")
        XCTAssertEqual(store.activeEngine, .google)
        XCTAssertEqual(store.loadedEngines, [.google, .deepL])
        XCTAssertEqual(store.generation, 1)
    }

    @MainActor
    func testNewTextResetsLoadedTabsAndReturnsToPreferredEngine() {
        let store = TranslationStore(settings: makeSettings())
        store.receive(text: "Hello")
        store.activeEngine = .deepL
        store.activeEngine = .macOS

        store.receive(text: "World")
        XCTAssertEqual(store.text, "World")
        XCTAssertEqual(store.activeEngine, .google)
        XCTAssertEqual(store.loadedEngines, [.google])
        XCTAssertEqual(store.generation, 2)
    }

    @MainActor
    func testSameTextAgainStillResets() {
        let store = TranslationStore(settings: makeSettings())
        store.receive(text: "Hello")
        store.activeEngine = .deepL

        store.receive(text: "Hello")
        XCTAssertEqual(store.loadedEngines, [.google])
        XCTAssertEqual(store.generation, 2)
    }

    @MainActor
    func testNewTextUsesCurrentPreferredEngine() {
        let settings = makeSettings()
        let store = TranslationStore(settings: settings)
        settings.preferredEngine = .deepL

        store.receive(text: "Hello")
        XCTAssertEqual(store.activeEngine, .deepL)
        XCTAssertEqual(store.loadedEngines, [.deepL])
    }
}
```

- [ ] **Action 7: Run the tests to make sure they fail**

Run: `xcodegen generate`, then the test command with `-only-testing:CopyCopyGoTests/TranslationStoreTests`.
Expected: FAIL with `cannot find 'TranslationStore' in scope`.

- [ ] **Action 8: Implement `TranslationStore`**

`CopyCopyGo/Translation/TranslationStore.swift`:

```swift
import Observation

@MainActor
@Observable
final class TranslationStore {
    @ObservationIgnored private let settings: Settings

    private(set) var text: String?
    private(set) var loadedEngines: Set<Engine> = []
    private(set) var generation = 0

    var activeEngine: Engine {
        didSet {
            if text != nil {
                loadedEngines.insert(activeEngine)
            }
        }
    }

    init(settings: Settings) {
        self.settings = settings
        activeEngine = settings.preferredEngine
    }

    func receive(text: String) {
        self.text = text
        generation += 1
        loadedEngines = []
        activeEngine = settings.preferredEngine
    }
}
```

`activeEngine`'s `didSet` runs on every assignment, even when the value does
not change, so `receive(text:)` ends with exactly the preferred engine loaded.

- [ ] **Action 9: Run all tests and make sure they pass**

Run: `xcodegen generate`, then the full test command from the overview.
Expected: PASS, exit 0, no warnings.

- [ ] **Action 10: Commit**

```bash
git add CopyCopyGo/Translation/TranslationStore.swift CopyCopyGoTests/TranslationStoreTests.swift
git commit -m "feat: track current text, active tab and loaded tabs"
```

## Wrap-Up

- [ ] Check this step off in the Steps list of `step-000-overview.md`
- [ ] Only if something could not be finished: record it in
      `step-999-leftovers.md` per the overview's Leftovers Protocol
- [ ] Commit the check-off (and any leftovers entry), per the overview's Workflow section
