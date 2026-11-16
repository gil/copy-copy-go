> **Do not edit this document after it's generated, except to tick a progress
> checkbox (`- [ ]` → `- [x]`).** It was produced by a planning skill. Any other
> edit — to scope, requirements, or wording — needs explicit user approval
> first. Once the described work is implemented, treat this document as possibly
> out of date: the code, tests, and non-planning docs are the source of truth,
> not this file.

## Workflow

- **Artifacts:** `docs` (spec: `docs/specs/`, plan: `docs/plans/`)
- **Commit policy:** main branch `main` (repo created with `git init -b main`)

# Copy Copy Go: Design

## Goal

A macOS menu bar app. When the user copies the same text twice in quick
succession (Cmd+C, Cmd+C), a popover opens under the menu bar icon showing a
translation of that text into the user's chosen target language.

The popover has three tabs, one per engine:

1. **Google**: Google Translate web page in a `WKWebView`.
2. **DeepL**: DeepL web translator in a `WKWebView`.
3. **macOS**: Apple's on-device Translation framework, rendered in native SwiftUI.

The content area of each tab is 375×667 points (iPhone SE). The web tabs request
the sites' mobile layout.

## Non-goals

- No API keys, no calls to private or undocumented APIs. Web tabs load the
  public translator pages exactly as a browser would.
- No floating panel near the cursor. The popover is the only surface.
- No translation history beyond the last text.
- No choice of source language. The source is always auto-detected.
- No Dock icon, no main window.

## Platform and tooling

- macOS 26+, Swift 6, SwiftUI hosted inside AppKit.
- Project generated with XcodeGen from `project.yml` (`brew install xcodegen`).
- App runs as an agent app (`LSUIElement = YES`).
- Not sandboxed (personal tool). If sandboxing is later enabled, it needs the
  outgoing network client entitlement.

## Behaviour

### Trigger

- The clipboard is checked every 0.1 s using `NSPasteboard.general.changeCount`.
- A trigger fires when two consecutive clipboard changes both contain the same
  string, and the second change happens no more than 0.5 s after the first.
- Ignored: non-text content, empty strings, strings that are only whitespace.
- After firing, the pair is consumed. A third quick copy does not fire again
  unless it is followed by a fourth one within 0.5 s.

### Opening and reopening

- On trigger: the text becomes the current text, the active tab is set to the
  preferred engine, all previously loaded tabs are discarded, and the popover
  opens under the status item.
- Clicking the menu bar icon toggles the popover. When opened this way, it shows
  the current text and the tab that was active when it closed, without
  reloading loaded tabs.
- Before any trigger has happened, the popover shows a short hint:
  "Copy text twice to translate."
- The popover closes on Esc or on click outside (`NSPopover.behavior = .transient`).

### Tabs and lazy loading

- Only the active tab loads. Other tabs load the first time they are selected
  for the current text.
- A loaded tab stays loaded until a new text arrives.

### Settings

Reached from a gear button in the popover. Stored in `UserDefaults`.

- **Preferred engine**: Google, DeepL, or macOS. Default: Google.
- **Target language**: one value from a fixed, hardcoded list. The list holds the
  languages that are both DeepL target languages and Apple Translation
  languages. Google supports all of them. Default: the system's preferred language if it is in the
  list, otherwise English.

Language codes: Google and DeepL take lowercase language codes in their URLs.
The engine URL builder maps each list entry to the code each engine expects.

## Components

| Unit | Responsibility | Depends on |
|---|---|---|
| `DoubleCopyDetector` | Pure function or struct: given the previous clipboard event (text, time) and the current one, returns whether to fire. | none |
| `ClipboardWatcher` | Polls `changeCount`, reads the string, feeds `DoubleCopyDetector`, calls a callback on fire. | AppKit, `DoubleCopyDetector` |
| `StatusBarController` | Owns the `NSStatusItem` and `NSPopover`. `show()` opens from code; icon click toggles. | AppKit |
| `TranslationStore` | Observable state: current text, active tab, set of loaded tabs. `receive(text:)` resets state. | `Settings` |
| `Settings` | Preferred engine and target language, backed by an injected `UserDefaults`. | Foundation |
| `EngineURL` | Builds Google and DeepL URLs from text and target language. | Foundation |
| `WebTab` | `WKWebView` wrapper at 375×667 with an iPhone Safari user agent, error and Retry state. | WebKit |
| `NativeTab` | Detects the source language with `NLLanguageRecognizer`, translates with the Translation framework, shows result or status. | Translation, NaturalLanguage |
| `PopoverView` | Tab bar, gear button, settings sheet, hosts the tabs. | all above |
| `AppDelegate` | Wires the watcher, store, and status bar controller together. | all above |

## URLs

- Google: `https://translate.google.com/?sl=auto&tl=<target>&text=<encoded>&op=translate`
- DeepL: `https://www.deepl.com/translator#auto/<target>/<encoded>`

Text is percent-encoded so that `?`, `&`, `#`, `/`, new lines and emoji survive.
Text is cut to 5,000 characters before encoding.

**Open item to check first during implementation:** whether DeepL accepts `auto`
as the source in the URL fragment. If it does not, use the language detected by
`NLLanguageRecognizer` as the DeepL source. If detection fails, fall back to
`auto` anyway and let the page handle it.

## Mobile layout

`WKWebView.customUserAgent` is set to a current iPhone Safari user agent string.
The web view frame is fixed at 375×667.

## Error handling

| Case | Behaviour |
|---|---|
| Clipboard content is not text | Ignored |
| Text is empty or only whitespace | Ignored |
| Text longer than 5,000 characters | Cut to 5,000 for web URLs. The macOS tab gets the full text. |
| Apple language pack not installed | The system download prompt appears through `translationTask` |
| Source language cannot be detected | The macOS tab shows "Couldn't detect language" |
| Language pair not supported by Apple | The macOS tab shows "Not supported" |
| Web page fails to load | The tab shows the error message and a Retry button |
| Google cookie consent page | The user accepts it once. The default persistent `WKWebsiteDataStore` keeps the cookie. |

## Privacy

Copied text goes to Google or DeepL only when their tab loads. The macOS tab
runs fully on device.

## Testing

Unit tests (XCTest, no mocks):

- `EngineURL`: correct URLs per engine and language, percent-encoding of special
  characters (`?`, `&`, `#`, `/`, new lines, emoji), truncation at 5,000.
- `DoubleCopyDetector`: same text within 0.5 s fires, same text after 0.5 s does
  not, different text does not, empty and whitespace-only do not, a third quick
  copy after a fire does not.
- `Settings`: defaults, save and load, using a dedicated `UserDefaults` suite
  that is removed after each test.
- `TranslationStore`: a new text resets loaded tabs and sets the preferred tab;
  reopening keeps text, active tab and loaded tabs.

Manual checks:

- Cmd+C twice in Safari, Notes, and VS Code opens the popover.
- Both web tabs show the mobile layout.
- DeepL `auto` URL behaviour (see the open item).
- Apple language pack download prompt appears for a missing pair.
- Clicking the icon after closing reopens the last translation.

Not covered: the content of the Google and DeepL pages, which can change at any
time.
