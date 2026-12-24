#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
. ./speech/dependency.sh
cd speech
export LIBRARY_PATH="$mlx_dir/lib${LIBRARY_PATH:+:$LIBRARY_PATH}"
if [ ! -f "$mlx_dir/lib/libmlxc.dylib" ]; then
    echo "Run ./speech/setup.sh to install MLX." >&2
    exit 1
fi
# Blood's native test host uses the executable-relative Frameworks path.
mkdir -p .blood/store-main/k2-tests
ln -sfn "$mlx_dir/lib" .blood/store-main/k2-tests/Frameworks
blood pkg fetch --frozen
blood test --engine native
blood check
blood lint asr
blood build asr.main -o run-asr
