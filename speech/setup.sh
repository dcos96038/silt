#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
. ./speech/dependency.sh
mkdir -p speech/.native
if [ -f "$mlx_dir/lib/libmlxc.dylib" ]; then exit 0; fi
tmp=$(mktemp -d "$PWD/speech/.native/build.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
git init -q "$tmp"
git -C "$tmp" fetch -q --depth 1 https://github.com/dcos96038/blood-mlx.git "$mlx_rev"
git -C "$tmp" checkout -q FETCH_HEAD -- setup.sh licenses
mkdir "$tmp/mlx"
"$tmp/setup.sh"
mv "$tmp/licenses" "$tmp/mlx/"
mv "$tmp/mlx" "$mlx_dir"
