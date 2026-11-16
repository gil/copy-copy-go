# Step 5: Menu Bar Popover

> **Do not edit this document after it's generated, except to tick a progress
> checkbox (`- [ ]` → `- [x]`).** It was produced by a planning skill. Any other
> edit — to scope, steps, requirements, or wording — needs explicit user
> approval first. Once the described work is implemented, treat this document as
> possibly out of date: the code, tests, and non-planning docs are the source of
> truth, not this file.

> Read `step-000-overview.md` in this directory before starting. It has the
> goal, architecture, workflow settings, global constraints, and leftovers protocol that apply
> to every step. This file assumes you have read it.

**Depends on:** `step-001-project-and-engine-urls.md`, `step-002-double-copy-detection.md`, `step-003-settings-and-store.md`, `step-004-native-tab.md`

**Files:**

- Create: `CopyCopyGo/Popover/WebTab.swift`
- Create: `CopyCopyGo/Popover/SettingsView.swift`
- Create: `CopyCopyGo/Popover/PopoverView.swift`
- Create: `CopyCopyGo/App/StatusBarController.swift`
- Modify: `CopyCopyGo/App/AppDelegate.swift` (replace the empty shell)

**Interfaces:**

- Consumes:
  - `CopyCopyGo/Translation/Engine.swift`: `enum Engine: String, CaseIterable, Identifiable, Sendable { case google, deepL, macOS }` with `var title: String`.
  - `CopyCopyGo/Translation/TargetLanguage.swift`: `struct TargetLanguage: Hashable, Identifiable, Sendable` with `var name: String`, `var appleLanguage: Locale.Language?`, and `static let all: [TargetLanguage]` (sorted by name).
  - `CopyCopyGo/Translation/EngineURL.swift`: `static func google(text: String, target: TargetLanguage) -> URL?`, `static func deepL(text: String, target: TargetLanguage) -> URL?`. Both return `nil` when the engine lacks the target, and already cut the text to 5,000 characters and percent-encode it.
  - `CopyCopyGo/Translation/Settings.swift`: `@MainActor @Observable final class Settings` with `init()` (uses `UserDefaults.standard`), `var preferredEngine: Engine`, `var targetLanguage: TargetLanguage`.
  - `CopyCopyGo/Translation/TranslationStore.swift`: `@MainActor @Observable final class TranslationStore` with `init(settings: Settings)`, `private(set) var text: String?`, `private(set) var target: TargetLanguage` (the target for the current text), `var availableEngines: [Engine]` (engines that support `target`), `var activeEngine: Engine` (starts on the preferred engine, or the first available one) (setting it marks that engine loaded when a text exists), `private(set) var loadedEngines: Set<Engine>`, `private(set) var generation: Int` (bumped on every new text), `func receive(text: String)`.
  - `CopyCopyGo/Clipboard/ClipboardWatcher.swift`: `@MainActor final class ClipboardWatcher` with `init(pasteboard: NSPasteboard = .general, onDoubleCopy: @escaping @MainActor (String) -> Void)` and `func start()`.
  - `CopyCopyGo/Popover/NativeTab.swift`: `struct NativeTab: View` with `init(text: String, target: Locale.Language)`.
- Produces: the finished app.

## Behaviour (from the spec)

- On trigger: the text becomes the current text, the active tab is set to the
  preferred engine, all previously loaded tabs are discarded, and the popover
  opens under the status item.
- Clicking the menu bar icon toggles the popover. When opened this way, it
  shows the current text and the tab that was active when it closed, without
  reloading loaded tabs.
- Before any trigger: the popover shows "Copy text twice to translate."
- The popover closes on Esc or on click outside (`NSPopover.behavior = .transient`).
- Only the active tab loads. Other tabs load the first time they are selected.
  Loaded tabs are kept alive but hidden so switching back does not reload.
- A tab is hidden when its engine can't translate into the target. If the
  preferred engine is hidden, the popover opens on the first visible tab
  (Google, DeepL, macOS).
- A new target in settings applies from the next double copy.
- Settings are reached from a gear button and shown in a sheet.
- A power button next to the gear quits the app. The app has no Dock icon and
  no menu, so this is the only way to quit it from the UI.
- Web tabs: `WKWebView`, `customUserAgent` set to an iPhone Safari user agent,
  error message plus a Retry button when loading fails. The default persistent
  `WKWebsiteDataStore` keeps Google's consent cookie.
- Content area: 375×667 points for every tab.

## Actions

- [ ] **Action 1: Implement `WebTab`**

No unit test: the page content is out of our control. Checked by hand in Action 7.

`CopyCopyGo/Popover/WebTab.swift`:

```swift
import SwiftUI
import WebKit

struct WebTab: View {
    let url: URL

    @State private var errorMessage: String?
    @State private var attempt = 0

    var body: some View {
        ZStack {
            MobileWebView(url: url) { errorMessage = $0 }
                .id(attempt)
            if let errorMessage {
                VStack(spacing: 12) {
                    Text(errorMessage)
                        .multilineTextAlignment(.center)
                    Button("Retry") {
                        self.errorMessage = nil
                        attempt += 1
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.background)
            }
        }
    }
}

private struct MobileWebView: NSViewRepresentable {
    static let iPhoneSafariUserAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1"

    let url: URL
    let onError: @MainActor (String) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onError: onError)
    }

    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.customUserAgent = Self.iPhoneSafariUserAgent
        webView.navigationDelegate = context.coordinator
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {}

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate {
        private let onError: @MainActor (String) -> Void

        init(onError: @escaping @MainActor (String) -> Void) {
            self.onError = onError
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: any Error) {
            report(error)
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: any Error) {
            report(error)
        }

        private func report(_ error: any Error) {
            let nsError = error as NSError
            guard !(nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled) else { return }
            onError(error.localizedDescription)
        }
    }
}
```

`NSURLErrorCancelled` fires when a page replaces its own navigation (common on
Google and DeepL). It is not a real failure, so it is skipped.

`updateNSView` is empty on purpose: the spec says a loaded tab stays loaded
until a new text arrives. A new text rebuilds the view through
`TranslationStore.generation`, and Retry rebuilds it through `attempt`.

- [ ] **Action 2: Implement `SettingsView`**

`CopyCopyGo/Popover/SettingsView.swift`:

```swift
import SwiftUI

struct SettingsView: View {
    @Bindable var settings: Settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Picker("Preferred engine", selection: $settings.preferredEngine) {
                ForEach(Engine.allCases) { engine in
                    Text(engine.title).tag(engine)
                }
            }
            Picker("Target language", selection: $settings.targetLanguage) {
                ForEach(TargetLanguage.all) { language in
                    Text(language.name).tag(language)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 320)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
    }
}
```

- [ ] **Action 3: Implement `PopoverView`**

`CopyCopyGo/Popover/PopoverView.swift`:

```swift
import AppKit
import SwiftUI

struct PopoverView: View {
    static let contentSize = CGSize(width: 375, height: 667)

    @Bindable var store: TranslationStore
    let settings: Settings

    @State private var isShowingSettings = false

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
                .frame(width: Self.contentSize.width, height: Self.contentSize.height)
        }
        .sheet(isPresented: $isShowingSettings) {
            SettingsView(settings: settings)
        }
    }

    private var header: some View {
        HStack {
            Picker("Engine", selection: $store.activeEngine) {
                ForEach(store.availableEngines) { engine in
                    Text(engine.title).tag(engine)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Button {
                isShowingSettings = true
            } label: {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.borderless)
            .help("Settings")

            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
            }
            .buttonStyle(.borderless)
            .help("Quit Copy Copy Go")
        }
        .padding(8)
    }

    @ViewBuilder
    private var content: some View {
        if let text = store.text {
            ZStack {
                ForEach(store.availableEngines) { engine in
                    if store.loadedEngines.contains(engine) {
                        let isActive = engine == store.activeEngine
                        tab(for: engine, text: text)
                            .opacity(isActive ? 1 : 0)
                            .allowsHitTesting(isActive)
                    }
                }
            }
            .id(store.generation)
        } else {
            Text("Copy text twice to translate.")
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func tab(for engine: Engine, text: String) -> some View {
        switch engine {
        case .google:
            if let url = EngineURL.google(text: text, target: store.target) {
                WebTab(url: url)
            }
        case .deepL:
            if let url = EngineURL.deepL(text: text, target: store.target) {
                WebTab(url: url)
            }
        case .macOS:
            if let language = store.target.appleLanguage {
                NativeTab(text: text, target: language)
            }
        }
    }
}
```

- [ ] **Action 4: Implement `StatusBarController`**

`CopyCopyGo/App/StatusBarController.swift`:

```swift
import AppKit
import SwiftUI

@MainActor
final class StatusBarController: NSObject {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let popover = NSPopover()

    init(content: some View) {
        super.init()
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: content)

        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "character.bubble", accessibilityDescription: "Copy Copy Go")
            button.target = self
            button.action = #selector(togglePopover)
        }
    }

    func show() {
        guard let button = statusItem.button else { return }
        NSApp.activate()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    @objc private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            show()
        }
    }
}
```

`NSApp.activate()` is needed because an agent app is never active on its own.
Without it, Esc and click-outside do not close the popover.

- [ ] **Action 5: Wire everything in `AppDelegate`**

Replace the whole content of `CopyCopyGo/App/AppDelegate.swift`:

```swift
import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings: Settings
    private let store: TranslationStore
    private var statusBar: StatusBarController?
    private var clipboardWatcher: ClipboardWatcher?

    override init() {
        settings = Settings()
        store = TranslationStore(settings: settings)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let statusBar = StatusBarController(content: PopoverView(store: store, settings: settings))
        let clipboardWatcher = ClipboardWatcher { [store] text in
            store.receive(text: text)
            statusBar.show()
        }
        clipboardWatcher.start()

        self.statusBar = statusBar
        self.clipboardWatcher = clipboardWatcher
    }
}
```

- [ ] **Action 6: Build and run all tests**

Run: `xcodegen generate`, then the build command, then the full test command from the overview.
Expected: both exit 0, no warnings.

- [ ] **Action 7: Run the manual checks with the user**

Launch: `open build/Build/Products/Debug/CopyCopyGo.app`

You cannot press keys or see the screen, so ask the user to run each check
and report pass or fail (AskUserQuestion, several questions per call):

1. A speech bubble icon is in the menu bar. There is no Dock icon.
2. Clicking the icon before any copy shows "Copy text twice to translate."
3. Cmd+C twice quickly on some text in Safari opens the popover on the Google tab with a translation.
4. Same in Notes.
5. Same in VS Code.
6. The Google and DeepL tabs show the mobile (phone) layout of each site.
7. DeepL shows the translation for an English text and for a non-English one (for example Dutch).
8. Switching to DeepL loads it. Switching back to Google does not reload Google.
9. Esc closes the popover. Clicking outside closes it.
10. Clicking the icon again shows the same text and the last active tab, with no reload.
11. The gear opens the settings sheet. Changing preferred engine and target language works, and both survive quitting and relaunching the app.
12. The macOS tab translates on device. For a language pair whose pack is not installed, Apple's download prompt appears.
13. With Wi-Fi off, a web tab shows an error and a Retry button. Retry works once Wi-Fi is back.
14. Google's cookie consent page, if it shows, stays accepted after relaunch.
15. Target Swahili with preferred engine macOS: only Google and DeepL tabs show, and a double copy opens on Google.
16. Target Aragonese: only the DeepL tab shows.
17. Target Thai: only the Google and macOS tabs show.
18. Changing the target with a text already shown keeps the current tabs. The next double copy uses the new target.
19. The power button next to the gear quits the app, and the menu bar icon goes away.

Quit (if check 19 has not already quit it): `osascript -e 'quit app "CopyCopyGo"'`

Known risk for check 11: a sheet inside a transient `NSPopover` may close the
popover when the sheet takes focus. If the user reports that, replace the sheet
with an inline swap in `PopoverView`. Remove the `.sheet` modifier and change
the `content` frame line in `body` to:

```swift
Group {
    if isShowingSettings {
        SettingsView(settings: settings, isPresented: $isShowingSettings)
    } else {
        content
    }
}
.frame(width: Self.contentSize.width, height: Self.contentSize.height)
```

and replace the whole of `CopyCopyGo/Popover/SettingsView.swift` with:

```swift
import SwiftUI

struct SettingsView: View {
    @Bindable var settings: Settings
    @Binding var isPresented: Bool

    var body: some View {
        Form {
            Picker("Preferred engine", selection: $settings.preferredEngine) {
                ForEach(Engine.allCases) { engine in
                    Text(engine.title).tag(engine)
                }
            }
            Picker("Target language", selection: $settings.targetLanguage) {
                ForEach(TargetLanguage.all) { language in
                    Text(language.name).tag(language)
                }
            }
            Button("Done") { isPresented = false }
        }
        .formStyle(.grouped)
    }
}
```

Rebuild and ask the user to recheck 11.

For any other failed check: fix it if the cause is in this app's code, rebuild,
and ask the user to recheck. If the cause is outside the app (a site change, a
macOS bug), record it in `step-999-leftovers.md`.

- [ ] **Action 8: Commit**

```bash
git add CopyCopyGo/Popover/WebTab.swift CopyCopyGo/Popover/SettingsView.swift CopyCopyGo/Popover/PopoverView.swift CopyCopyGo/App/StatusBarController.swift CopyCopyGo/App/AppDelegate.swift
git commit -m "feat: show translations in a menu bar popover"
```

## Wrap-Up

- [ ] Check this step off in the Steps list of `step-000-overview.md`
- [ ] Only if something could not be finished: record it in
      `step-999-leftovers.md` per the overview's Leftovers Protocol
- [ ] Commit the check-off (and any leftovers entry), per the overview's Workflow section
