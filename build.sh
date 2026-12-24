#!/bin/sh
set -eu
cd "$(dirname "$0")"
export PATH="$HOME/.blood/bin:/opt/homebrew/bin:$PATH"
identity="Silt Local Development"
if ! security find-identity -p codesigning | grep -Fq "\"$identity\""; then
    echo "Run ./setup-signing.sh to create the local signing identity." >&2
    exit 1
fi
(cd engine && blood test && blood check && blood lint main.blood speech.blood && blood build -o engine)
(cd desktop && blood test && blood check && blood lint app && blood build desktop.main -o silt)
(cd live && blood check && blood lint main.blood && blood build -o preview)
desktop/silt --check-ui
test -x /opt/homebrew/bin/whisper-cli
test -x /opt/homebrew/bin/llama-completion
shasum -a 256 -c models.sha256
# Sign helper executables before assembling the enclosing app bundle.
helpers=$(mktemp -d)
trap 'rm -rf "$helpers"' EXIT
cp engine/engine "$helpers/engine"
cp live/preview "$helpers/SiltLive"
codesign --force --sign "$identity" "$helpers/SiltLive"
codesign --force --sign "$identity" "$helpers/engine"
dir="${APP_PATH:-Silt.app}/Contents"
mkdir -p "$dir/MacOS" "$dir/Resources"
cp Info.plist "$dir/"
cp "$helpers/engine" "$helpers/SiltLive" "$dir/MacOS/"
cp -c models/qwen35.gguf models/ggml-large-v3.bin models/silero.bin "$dir/Resources/"
cp desktop/silt "$dir/MacOS/Silt"
cp desktop/objc/LICENSE "$dir/Resources/Blood-LICENSE.txt"
codesign --force --sign "$identity" "${APP_PATH:-Silt.app}"
codesign --verify --deep --strict "${APP_PATH:-Silt.app}"
# A per-build cdhash would invalidate previously granted capture permissions.
if ! codesign -dr - "${APP_PATH:-Silt.app}" 2>&1 | grep -Fq 'designated => identifier "local.silt.notebook" and certificate leaf = H"'; then
    echo "Silt requires a stable certificate-based identity." >&2
    exit 1
fi
