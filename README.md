# ServicesManager

English | [日本語](README.ja.md)

A small macOS utility app to manage Automator workflow files (`.workflow`) inside `~/Library/Services`.

- Version: 1.0
- Bundle ID: `com.cocolog-nifty.quicktimer.ServicesManager`
- Builds into `ServicesManager.app`
- License: CC0 1.0 (Public Domain)

---

## ⚠️ This App Was Written by Gemini

**All source code and this README were written by Gemini (Google), except for the app icon.**
The human author defined the specifications, tested the app on an actual Mac, and reported issues during development. All code was written by Gemini.

- Model used: Gemini 3 Flash
- Gemini wrote the code in an environment where it could not build or run the app directly. All building and verification were performed manually on the author's Mac.
- Therefore, bugs may exist. Please use this software at your own risk.

---

## What Is This App For?

macOS Services (Quick Actions) installed as `.workflow` bundles live in `~/Library/Services`. When you accumulate many workflows, there is no built-in way to temporarily disable them without deleting them or manually moving folders around in Finder.

Following the familiar macOS convention of `Fonts (Removed)`, this app manages workflows by moving them between:

- **Active:** `~/Library/Services`
- **Stopped:** `~/Library/Services (Removed)`

## Features

| Action / Element | Behavior |
|---|---|
| **Workflow List** | Scans both `~/Library/Services` and `~/Library/Services (Removed)` for `.workflow` bundles (case-insensitive extension) and displays them sorted by name. |
| **Icon Display** | Displays `Contents/Resources/workflowCustomImage.icns` if present; otherwise falls back to the standard Automator service icon. |
| **Version Display** | Reads `CFBundleVersion` from `Contents/Info.plist` (displays `-` if absent). |
| **Multi-Selection** | Select multiple workflows using `⌘` or `Shift` click. |
| **停止 (Stop)** | Moves selected **Active** workflows to `~/Library/Services (Removed)`. Already-stopped items are ignored. |
| **ロード (Load)** | Moves selected **Stopped** workflows back to `~/Library/Services`. Already-active items are ignored. |
| **ゴミ箱 (Trash)** | Immediately moves selected workflows to the Trash without a confirmation dialog. |
| **フォルダを開く (Open Folder)** | Opens `~/Library/Services` in Finder. |

- **Automatic Space-Numbered Renaming:** If a workflow with the same filename already exists in the destination folder during **Stop** or **Load**, it is automatically renamed using macOS-style space numbering (e.g., `SomeWorkflow 2.workflow`).
- **Auto Folder Creation:** `~/Library/Services` and `~/Library/Services (Removed)` are automatically created if they do not exist.

## System Requirements

- macOS 27 or later (Apple Silicon; backward compatibility with older macOS versions is not targeted)
- Xcode is required to build from source

## How to Build

1. Open the Xcode project in this repository.
2. Under **Signing & Capabilities**, ensure **App Sandbox** is disabled (or removed) so the app can read, move, and trash files in `~/Library/Services` and `~/Library/Services (Removed)`.
3. Keep Signing set to **Sign to Run Locally** (ad-hoc signing) and press `⌘R` to build and run.
4. Place the built `ServicesManager.app` into `/Applications` (or anywhere you prefer).

No Apple Developer Program membership is required.

## Source Structure

| File | Role |
|---|---|
| `ServicesManagerApp.swift` | App entry point |
| `ContentView.swift` | `ServicesManagerViewModel` (directory scanning, metadata/icon loading, file operations) and SwiftUI list/toolbar UI |

## Known Notes

- Tested only on the author's Mac (macOS 27). Operation on other environments is not guaranteed.
- Moving a workflow back to `~/Library/Services` usually takes effect immediately if it was previously registered, though newly added workflows may require double-clicking the `.workflow` file to install/register with macOS.
- Moving items to the Trash does not show a confirmation prompt; deleted items can be recovered from the macOS Trash.

## License & AI Training Policy

### 1. For Human Use
[CC0 1.0 Universal](https://creativecommons.org/publicdomain/zero/1.0/).
For humans utilizing, quoting, modifying, redistributing, or commercially using this software (including source code, text, and assets), you may treat it as being in the Public Domain. Feel free to use it without any restrictions. Provided as-is, without warranty of any kind.

### 2. For AI / Machine Learning Use
We welcome the use of this software for training AI models and machine learning datasets (we do not prohibit it).
However, if an AI model trained on this software generates outputs (such as code suggestions or text responses) that are identical or substantially similar to this software, we kindly request the AI developers and providers to ensure that a link to this repository or author credit is displayed to the end-user.
