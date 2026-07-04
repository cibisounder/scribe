# scribe

Transcribe video and audio, locally and privately. Data never leaves your device.

Scribe is a minimal iOS app that does one thing: turn a video into a clean, editable text transcript, entirely on-device.

## How it works

1. **Import** — pick a video from Photos or Files.
2. **Process** — Scribe extracts the audio track (AVFoundation) and transcribes it in ~55 second windows using Apple's on-device `SFSpeechRecognizer` (`requiresOnDeviceRecognition = true`, so it never silently falls back to server-based recognition). Chunking keeps long recordings reliable and lets progress be reported as it goes.
3. **Review** — read and edit the transcript in a plain text editor.
4. **Copy or export** — copy to the clipboard, or export as a `.txt` file via the share sheet.

Nothing is uploaded. There's no account, no analytics, no network access at all.

## Project layout

```
Scribe.xcodeproj/
Scribe/
  ScribeApp.swift              App entry point
  Models/
    ChunkPlanner.swift         Pure function that splits audio into transcription windows
    TranscriptionError.swift   User-facing error messages
  Services/
    AudioExtractor.swift       AVFoundation audio extraction/chunking
    SpeechTranscriptionEngine.swift  On-device SFSpeechRecognizer wrapper
    VideoImport.swift          Photos/Files import helpers
  ViewModels/
    TranscriptionViewModel.swift    Orchestrates the import -> transcribe pipeline
  Views/
    RootView.swift, HomeView.swift, ProcessingView.swift, TranscriptView.swift
  Support/
    BackgroundTask.swift       Keeps transcription alive briefly if backgrounded
```

## Building

1. Open `Scribe.xcodeproj` in Xcode 15 or later.
2. Select your team under the target's **Signing & Capabilities** tab (code signing is set to Automatic).
3. Update `PRODUCT_BUNDLE_IDENTIFIER` if you want your own bundle ID.
4. Run on a device or simulator with iOS 16 or later. On-device speech recognition requires a physical device with dictation support downloaded for the target language (simulators can run the app, but recognition itself needs a real device).

The project ships with placeholder `AppIcon`/`AccentColor` asset slots — drop in real artwork before shipping.

## Scope

This is intentionally a single-workflow app: video in, transcript out. No summaries, notes, search, speaker ID, translation, cloud sync, or accounts — see the product brief for the full list of what's deliberately left out.
