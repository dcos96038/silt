#!/bin/bash
# Integration test with local speech. The fixture is never copied into a notebook.
set -euo pipefail
if (( $# < 2 )); then
    echo "Usage: $0 /path/to/Silt.app /path/to/speech.wav [expected-word ...]" >&2
    exit 2
fi
app=$(cd "$1/Contents" && pwd)
source_file=$2
shift 2
umask 077
work=$(mktemp -d)
worker=""
cleanup() {
    if [[ -n "$worker" ]]; then
        kill "$worker" 2>/dev/null || true
        wait "$worker" 2>/dev/null || true
    fi
    rm -rf "$work"
}
trap cleanup EXIT
ffmpeg -loglevel error -i "$source_file" -ac 1 -ar 16000 -af aresample=16000,asetnsamples=n=48000:p=0 \
    -c:a pcm_f32le -f segment -segment_time 3 "$work/part%06d.caf"
cd "$work"
touch active
"$app/MacOS/SiltASR" serve "$app/Resources" auto &
worker=$!
count=0
for part in part*.caf; do
    mkdir block
    mv "$part" block/system.caf
    (cd block && "$app/MacOS/engine" "$app/Resources" es --live)
    for ((i=0;i<1125;i++)); do
        [[ -f block/Transcript.txt ]] && break
        kill -0 "$worker"
        sleep .04
    done
    mv block/Transcript.txt draft
    rm -rf block
    count=$((count+1))
done
rm active
wait "$worker"
worker=""
(( count >= 5 ))
grep -q '] System  ' draft
if grep -q '] Me  ' draft; then exit 1; fi
for word in "$@"; do grep -Fqi -- "$word" draft; done
echo "Verified $count updates from one Parakeet worker."
