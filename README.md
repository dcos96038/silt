# Silt

Silt is a local meeting notebook for macOS on Apple Silicon written in [Blood](https://blood-lang.org/). Capture system audio and an optional microphone, take notes, and generate time-stamped transcripts and Spanish summaries on your Mac.

**Experimental.** Built with Blood 0.0.22. The interface uses AppKit and the capture path uses ScreenCaptureKit through the Objective-C runtime. Live capture and permissions can vary by macOS version.

## Using Silt

Open Silt.app, choose Spanish, English or automatic detection, then select Record meeting. Grant system audio and optional microphone access. Obtain consent first. All system audio including notifications may be captured. Headphones reduce echo.

Select Stop & transcribe and wait before quitting. Summary generates a Spanish draft from notes and transcript with a final consolidation pass when the input exceeds 14,000 UTF-8 bytes. Verify names, dates and commitments. Channel labels indicate audio source only.

## Data

Sessions live under ~/Library/Application Support/Silt in plaintext. Show files in Finder opens the session. Quit before deleting a folder. Audio and subtitle intermediates are removed after successful transcription. Failed or interrupted sessions may retain them. Retry from the meeting or delete its files. Temporary summary inputs are removed on normal completion. System backups and crash recovery are outside Silt's control. No account or network connection is required at runtime.

## Build

Use macOS 26 or newer on Apple Silicon, Xcode command line tools, [Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22), and Homebrew in `/opt/homebrew`. The build uses the local login keychain for signing. Review `setup-signing.sh` before running it. It imports a self-signed code-signing identity named Silt Local Development and does not change system trust settings.

Install the inference tools and download Whisper Large v3, Silero VAD and Qwen3.5 9B Q4_K_M weights once.

```sh
brew install whisper-cpp llama.cpp
mkdir -p models
curl -fL https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-large-v3.bin -o models/ggml-large-v3.bin
curl -fL https://huggingface.co/ggml-org/whisper-vad/resolve/main/ggml-silero-v6.2.0.bin -o models/silero.bin
curl -fL https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/resolve/main/Qwen3.5-9B-Q4_K_M.gguf -o models/qwen35.gguf
./setup-signing.sh
./build.sh
open Silt.app
```

Blood runs afconvert, whisper-cli and offline llama-completion, and parses and merges SRT tracks. The desktop workspace implements the window, capture, readers and session storage in Blood using the macOS Objective-C runtime, AppKit, ScreenCaptureKit and AVFoundation. The engine package runs in a separate process. The bundle depends on the installed Homebrew binaries. Run setup-signing.sh once to create a local code-signing identity in the login keychain. Approve codesign in the macOS Keychain dialog. Keep this identity across builds so macOS can recognize Silt after updates. This certificate is for local builds only. It is not a Developer ID for distribution.

## Project layout

| Path | Purpose |
| --- | --- |
| [desktop/app/main.blood](desktop/app/main.blood) | App lifecycle, events and recording state |
| [desktop/app/window.blood](desktop/app/window.blood) | Window layout and controls |
| [desktop/app/audio.blood](desktop/app/audio.blood) | ScreenCaptureKit callbacks and audio tracks |
| [desktop/app/readers.blood](desktop/app/readers.blood) | Transcript grouping and summary formatting |
| [desktop/app/sessions.blood](desktop/app/sessions.blood) | Local storage and background jobs |
| [engine/main.blood](engine/main.blood) | Audio conversion, speech recognition, timeline merge and summary generation |

The vendored [Objective-C support package](desktop/objc) is from Blood v0.0.22 under its [MIT license](desktop/objc/LICENSE). Model weights and third-party binaries are downloaded separately and remain subject to their respective licenses.

## Verification

```sh
(cd engine && blood test --engine native && blood check && blood lint)
(cd desktop && blood test --engine native && blood check && blood lint app)
Silt.app/Contents/MacOS/Silt --check-ui
```

For a smoke test use a local CAF with clear English speech. This sends PCM through both audio callbacks, checks both labels and cleanup, and summarizes the resulting transcript in a temporary notebook. It does not check live device permissions. The --check-ui option exercises the interface with synthetic meetings.

```sh
Silt.app/Contents/MacOS/Silt --smoke /absolute/path/to/speech.caf
```
