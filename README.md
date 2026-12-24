# Silt

Silt is a local meeting notebook for macOS on Apple Silicon built with [Blood](https://blood-lang.org/) and [blood-mlx](https://github.com/dcos96038/blood-mlx) for native speech recognition. Capture system audio and an optional microphone, take notes, and generate time-stamped transcripts and Spanish summaries on your Mac.

**Experimental.** Built with Blood 0.0.22. The interface uses AppKit and the capture path uses ScreenCaptureKit through the Objective-C runtime. Live capture and permissions can vary by macOS version.

## Using Silt

Open Silt.app, choose Spanish, English or automatic detection, then select Record meeting. Grant system audio and optional microphone access. Obtain consent first. All system audio including notifications may be captured. Headphones reduce echo.

The Blood UI live window floats above the main window during recording. The Live transcript tab also shows the draft, even when the floating window is closed. Use Live to reopen it, A− and A+ to change the text size, and Pause display to pause updates while audio capture continues. Drafts appear newest first. Parakeet TDT v3 loads once per recording and detects the spoken language automatically. Silt submits the first three seconds of audio, then revises the current phrase as more speech arrives. Timing depends on model startup and inference. Closing the viewer does not interrupt transcription.

Select Stop & transcribe and wait before quitting. Silt waits for any active preview, then runs Qwen3-ASR 1.7B (8-bit) on the original tracks using the selected language. The draft can change, and the last partial block is included in the final pass. Summary generates a Spanish draft from notes and transcript with a final consolidation pass when the input exceeds 14,000 UTF-8 bytes. Verify names, dates and commitments. Channel labels indicate audio source only.

## Data

Sessions live under ~/Library/Application Support/Silt in plaintext. Show files in Finder opens the session. Select **Delete meeting…** and confirm **Move to Trash** to move the entire meeting folder, including notes, transcripts, summaries and any remaining audio, to the macOS Trash. Deletion is disabled during recording and processing. To restore a meeting, move its folder back into the Silt directory and reopen Silt. Audio and subtitle intermediates are removed after successful transcription. Failed or interrupted sessions may retain them. Retry from the meeting or move it to Trash. Draft audio and text live under a hidden .live-* directory in each meeting and are removed on normal stop. Interrupted sessions may retain those files. Temporary summary inputs are removed on normal completion. System backups and crash recovery are outside Silt's control. No account or network connection is required at runtime.

## Build

Use macOS 26 or newer on Apple Silicon, Xcode command line tools, [Blood 0.0.22](https://github.com/anomalyco/blood/releases/tag/v0.0.22), and Homebrew in `/opt/homebrew`. The build uses the local login keychain for signing. Review `setup-signing.sh` before running it. It imports a self-signed code-signing identity named Silt Local Development and does not change system trust settings.

Install the local runtime and weights once. The setup script builds the native MLX C library and downloads the pinned Parakeet, Qwen3-ASR and Silero checkpoints. No Python installation is required. The build verifies model checksums before signing.

```sh
brew install llama.cpp
./setup-asr.sh
curl -fL https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/resolve/main/Qwen3.5-9B-Q4_K_M.gguf -o models/qwen35.gguf
./setup-signing.sh
./build.sh
open Silt.app
```

Blood runs afconvert, local MLX speech recognition and offline llama-completion, and parses and merges SRT tracks. The desktop workspace implements the window, capture, readers and session storage in Blood using the macOS Objective-C runtime, AppKit, ScreenCaptureKit and AVFoundation. The engine package runs in a separate process. The bundle includes its MLX libraries and uses Homebrew llama-completion for summaries. Run setup-signing.sh once to create a local code-signing identity in the login keychain. Approve codesign in the macOS Keychain dialog. Keep this identity across builds so macOS can recognize Silt after updates. This certificate is for local builds only. It is not a Developer ID for distribution.

## Project layout

| Path | Purpose |
| --- | --- |
| [desktop/app/main.blood](desktop/app/main.blood) | App lifecycle, events and recording state |
| [desktop/app/window.blood](desktop/app/window.blood) | Window layout and controls |
| [desktop/app/audio.blood](desktop/app/audio.blood) | ScreenCaptureKit callbacks and audio tracks |
| [desktop/app/readers.blood](desktop/app/readers.blood) | Transcript grouping and summary formatting |
| [desktop/app/sessions.blood](desktop/app/sessions.blood) | Local storage and background jobs |
| [live/main.blood](live/main.blood) | Standalone Blood UI caption window |
| [desktop/app/live.blood](desktop/app/live.blood) | Incremental capture, draft jobs and offsets |
| [desktop/app/retention.blood](desktop/app/retention.blood) | Recording lifecycle and cleanup rules |
| [engine/speech.blood](engine/speech.blood) | Blood Audio level measurement, gain control and rumble filtering |
| [blood-mlx](https://github.com/dcos96038/blood-mlx/tree/main/mlx) | Reusable Blood bindings to the native MLX C API |
| [speech/asr](speech/asr) | Offline Parakeet, Qwen3-ASR, Silero and pause selection in Blood |
| [engine/main.blood](engine/main.blood) | Audio conversion, speech recognition, timeline merge and summary generation |

Blood resolves the MLX bindings from GitHub at the revision pinned in [the ASR manifest](speech/asr/package.blood). After changing the revision, run `(cd speech && blood pkg lock)` and `./speech/setup.sh` to install the matching native runtime. The app runs offline after setup and build.

The vendored [Objective-C support package](desktop/objc) is from Blood v0.0.22 under its [MIT license](desktop/objc/LICENSE). Model weights and third-party binaries are downloaded separately and remain subject to their respective licenses.

## Processing and retention

Structured tasks prepare microphone and system tracks concurrently. Each track is resampled to mono 16 kHz with afconvert. Blood Audio decodes PCM, measures levels and encodes the conditioned WAV. A high-pass filter and soft attenuation of low-level frames reduce rumble and quiet background noise without removing time. Silero VAD filters out windows without speech. Each channel has its own buffer and clock. Parakeet revises provisional words until Silt finds a low-energy point near 12 seconds. The remaining audio carries into the next update. Qwen uses longer windows, looking for quiet near 24 seconds, and timestamps the speech groups inside them. During nonstop speech a bounded window can still split a word. The workers load local SafeTensors files from the app bundle and do not fetch models at runtime.

The model checker explores the finite lifecycle used by the app and also tests a deliberately unsafe transition. A preview cannot authorize deletion of the original tracks. The final worker must succeed and the app must read back a nonempty transcript after atomic replacement. This model assumes that the file system and worker report results accurately. It does not prove recognition quality or crash durability.

## Verification

```sh
./speech/build.sh
(cd engine && blood test --engine native && blood check && blood lint main.blood speech.blood)
(cd desktop && blood test --engine native && blood check && blood lint app)
(cd live && blood check && blood lint main.blood)
Silt.app/Contents/MacOS/Silt --check-ui
```

For a smoke test use a local CAF with clear English or Spanish speech. This sends PCM through both audio callbacks, checks that a draft exists before stop, verifies both labels and cleanup, and summarizes the resulting transcript in a temporary notebook. It does not check live device permissions. The --check-ui option exercises the interface with synthetic meetings.

```sh
Silt.app/Contents/MacOS/Silt --smoke /absolute/path/to/english.caf
Silt.app/Contents/MacOS/Silt --smoke-es /absolute/path/to/spanish.caf
```

To test the packaged live worker across multiple updates, supply at least 15 seconds of local speech. This optional test uses ffmpeg to split the fixture into three-second blocks. Additional arguments are words expected in the revised draft.

```sh
./speech/check-stream.sh Silt.app /absolute/path/to/spanish.wav
```
