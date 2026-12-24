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
./speech/build.sh
. ./speech/dependency.sh
test -x /opt/homebrew/bin/llama-completion
shasum -a 256 -c models.sha256
# Sign helper executables before assembling the enclosing app bundle.
helpers=$(mktemp -d)
trap 'rm -rf "$helpers"' EXIT
cp engine/engine "$helpers/engine"
cp speech/run-asr "$helpers/SiltASR"
codesign --force --sign "$identity" "$helpers/SiltASR"
cp live/preview "$helpers/SiltLive"
codesign --force --sign "$identity" "$helpers/SiltLive"
codesign --force --sign "$identity" "$helpers/engine"
dir="${APP_PATH:-Silt.app}/Contents"
mkdir -p "$dir/MacOS" "$dir/Resources" "$dir/Frameworks"
cp Info.plist "$dir/"
cp "$helpers/engine" "$helpers/SiltLive" "$helpers/SiltASR" "$dir/MacOS/"
cp "$mlx_dir/lib/"*.dylib "$dir/Frameworks/"
cp "$mlx_dir/lib/"mlx.metallib "$dir/Resources/"
ln -sfn ../Resources/mlx.metallib "$dir/Frameworks/mlx.metallib"
for dylib in "$dir/Frameworks/"*.dylib; do
    codesign --force --sign "$identity" "$dylib"
done
rm -f "$dir/Resources/asr.py" "$dir/Resources/asr-python"
# Rebuilds replace only files managed by Silt. Copy just the verified model files.
while read -r digest source; do
    target="$dir/Resources/${source#models/}"
    mkdir -p "$(dirname "$target")"
    cp -c "$source" "$target.new"
    mv -f "$target.new" "$target"
done < models.sha256
rm -f "$dir/Resources/ggml-large-v3.bin" "$dir/Resources/ggml-large-v3-turbo.bin" "$dir/Resources/silero.bin"
cp desktop/silt "$dir/MacOS/Silt"
cp desktop/objc/LICENSE "$dir/Resources/Blood-LICENSE.txt"
cp "$mlx_dir/licenses/"*.txt speech/licenses/*.txt "$dir/Resources/"
codesign --force --sign "$identity" "${APP_PATH:-Silt.app}"
codesign --verify --deep --strict "${APP_PATH:-Silt.app}"
# A per-build cdhash would invalidate previously granted capture permissions.
if ! codesign -dr - "${APP_PATH:-Silt.app}" 2>&1 | grep -Fq 'designated => identifier "local.silt.notebook" and certificate leaf = H"'; then
    echo "Silt requires a stable certificate-based identity." >&2
    exit 1
fi
