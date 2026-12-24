#!/bin/sh
# One-time installation. Nothing is downloaded during a meeting.
set -eu
cd "$(dirname "$0")"
./speech/setup.sh
fetch_model() {
    dest="models/$1"
    repo="$2"
    revision="$3"
    shift 3
    mkdir -p "$dest"
    for file in "$@"; do
        if [ ! -s "$dest/$file" ]; then
            curl -fsSL --retry 3 "https://huggingface.co/mlx-community/$repo/resolve/$revision/$file" -o "$dest/$file.part"
            mv "$dest/$file.part" "$dest/$file"
        fi
    done
}
fetch_model parakeet parakeet-tdt-0.6b-v3 ed2b7e8c15f9aaa0b5772e2efb986255eaef7e15 \
    config.json model.safetensors tokenizer.model tokenizer.vocab vocab.txt
fetch_model qwen3-asr Qwen3-ASR-1.7B-8bit a8379a2e2f9e313c9292cdf1af4055ab56d50d55 \
    chat_template.json config.json generation_config.json merges.txt model.safetensors \
    model.safetensors.index.json preprocessor_config.json tokenizer_config.json vocab.json
fetch_model silero-vad silero-vad 7bc17f22d3c0451bd3a6cd71e759b009271ff49a config.json model.safetensors
