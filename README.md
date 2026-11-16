# Copy Copy Go

A macOS menu bar app. Copy the same text twice in a row (Cmd+C, Cmd+C) and a popover shows its translation. It can use Google Translate, DeepL, or Apple's on-device Translation framework.

## Why

I used the official DeepL app for this for years. But I only need quick translations, and the app kept getting bigger and updating all the time. So I built a small, simple tool that does just that one job.

## Requirements

- macOS 26.0 or later
- Xcode with Swift 6
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`

## Install

Build a Release version and copy it to `/Applications`:

```sh
xcodegen generate
xcodebuild -project CopyCopyGo.xcodeproj -scheme CopyCopyGo -configuration Release -destination 'platform=macOS' -derivedDataPath build -quiet build
cp -R build/Build/Products/Release/CopyCopyGo.app /Applications/
```

The app is signed ad-hoc, so macOS may ask for permissions again after you reinstall it.

## Build

The Xcode project is generated from `project.yml` and is git-ignored. Don't edit it by hand.

```sh
xcodegen generate
xcodebuild -project CopyCopyGo.xcodeproj -scheme CopyCopyGo -destination 'platform=macOS' -derivedDataPath build -quiet build
open build/Build/Products/Debug/CopyCopyGo.app
```

The app has no Dock icon. Look for it in the menu bar.

## Test

```sh
xcodebuild -project CopyCopyGo.xcodeproj -scheme CopyCopyGo -destination 'platform=macOS' -derivedDataPath build -quiet test
```
