# Copy Copy Go Implementation Plan

> **Do not edit this document after it's generated, except to tick a progress
> checkbox (`- [ ]` → `- [x]`).** It was produced by a planning skill. Any other
> edit — to scope, steps, requirements, or wording — needs explicit user
> approval first. Once the described work is implemented, treat this document as
> possibly out of date: the code, tests, and non-planning docs are the source of
> truth, not this file.

> **For agentic workers:** You are executing one step of this plan in a clean
> session with no prior context. Read this overview fully, then read your
> assigned step file. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A macOS menu bar app that opens a translation popover (Google, DeepL, macOS tabs) when the user copies the same text twice within 0.5 s.

**Architecture:** An AppKit agent app owns an `NSStatusItem` and a transient `NSPopover` that hosts SwiftUI views. A `ClipboardWatcher` polls `NSPasteboard.general.changeCount` every 0.1 s and feeds a pure `DoubleCopyDetector`. On a fire, an `@Observable` `TranslationStore` resets and the popover opens. Web tabs are `WKWebView`s loading public translator URLs built by `EngineURL`. The macOS tab uses Apple's Translation framework on device.

**Tech Stack:** Swift 6, SwiftUI, AppKit, WebKit, Translation, NaturalLanguage, XCTest, XcodeGen, Xcode 27.

**Spec:** `docs/specs/2026-11-16-copy-copy-go-design.md`

## Workflow

- **Artifacts:** `docs` (spec: `docs/specs/`, plan: `docs/plans/`)
- **Commit policy:** main branch `main` (repo created with `git init -b main`)

Commit only to the branch above. If HEAD is elsewhere, stop and ask. With
`no commits`, skip every commit action. If the artifacts are outside the repo,
never commit plan files (check-offs, leftovers).

## Global Constraints

- macOS 26+, Swift 6, SwiftUI hosted inside AppKit.
- Project generated with XcodeGen from `project.yml` (`brew install xcodegen`). The generated `CopyCopyGo.xcodeproj/` is git-ignored. Never edit it by hand.
- App runs as an agent app (`LSUIElement = YES`). No Dock icon, no main window.
- Not sandboxed.
- No API keys, no calls to private or undocumented APIs. Web tabs load the public translator pages exactly as a browser would.
- The content area of each tab is 375×667 points.
- Clipboard is checked every 0.1 s. Double copy window is 0.5 s.
- Text is cut to 5,000 characters for web URLs. The macOS tab gets the full text.
- Unit tests use XCTest, no mocks.
- No code comments unless a competent engineer would be surprised or misled without one. Prefer clear names.
- No linter is set up. Treat every compiler warning as something to fix before committing.
- Test classes are not `@MainActor`. Mark individual test methods `@MainActor` when they touch `@MainActor` types. Do not override `setUp`/`tearDown`; use `addTeardownBlock`.

## Source Layout

```
project.yml
.gitignore
CopyCopyGo/
  App/          main.swift, AppDelegate.swift, StatusBarController.swift
  Clipboard/    DoubleCopyDetector.swift, ClipboardWatcher.swift
  Translation/  Engine.swift, TargetLanguage.swift, EngineURL.swift,
                SourceLanguageDetector.swift, Settings.swift, TranslationStore.swift
  Popover/      PopoverView.swift, SettingsView.swift, WebTab.swift,
                NativeTab.swift, NativeTranslationState.swift
CopyCopyGoTests/
```

## Commands

Run all commands from the repo root `/Users/gil/dev/copy-copy-go`.

- Regenerate the Xcode project (needed after adding or removing any file):
  `xcodegen generate`
- Build:
  `xcodebuild -project CopyCopyGo.xcodeproj -scheme CopyCopyGo -destination 'platform=macOS' -derivedDataPath build -quiet build`
- Run all tests:
  `xcodebuild -project CopyCopyGo.xcodeproj -scheme CopyCopyGo -destination 'platform=macOS' -derivedDataPath build -quiet test`
- Run one test class: add `-only-testing:CopyCopyGoTests/<ClassName>` to the test command.
- Launch the app: `open build/Build/Products/Debug/CopyCopyGo.app`
- Quit the app: `osascript -e 'quit app "CopyCopyGo"'`

With `-quiet`, a passing run prints little and exits 0. A failing run prints
`error:` lines and exits non-zero.

## Steps

- [ ] `step-001-project-and-engine-urls.md`: XcodeGen project, `Engine`, `TargetLanguage`, `SourceLanguageDetector`, `EngineURL`, with tests
- [ ] `step-002-double-copy-detection.md`: `DoubleCopyDetector` with tests, and `ClipboardWatcher`
- [ ] `step-003-settings-and-store.md`: `Settings` and `TranslationStore`, with tests
- [ ] `step-004-native-tab.md`: `NativeTab` view and `NativeTranslationState`, with tests
- [ ] `step-005-menu-bar-popover.md`: status item, popover, web tabs, settings sheet, quit button, app wiring, manual checks

Step 001 comes first. Steps 002, 003 and 004 each depend only on 001 and can
run in any order. Step 005 depends on all of them.

## Leftovers Protocol

Finishing your step completely is the goal. `step-999-leftovers.md` is a
last resort for work that genuinely cannot happen in your session (a missing
credential, an upstream bug, a discovery that changes scope). It is not a
place to park work that is hard, boring, or long.

If you must defer something, append an entry to `step-999-leftovers.md` in
this directory (create the file if it doesn't exist):

### [step file] - [short title]

- **What:** the undone work, specific enough to act on without your
  session's context
- **Why deferred:** the concrete blocker
- **Where:** files and tests involved
- **Done when:** how to verify it's resolved

Write down everything you defer. If it's not done and not in leftovers,
it's lost.
