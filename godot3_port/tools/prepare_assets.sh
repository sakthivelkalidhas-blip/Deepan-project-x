#!/usr/bin/env bash
set -euo pipefail

# Dequantize each source once, using a temporary directory so generated files
# cannot be picked up by the q-*.glb input glob on a later run.
temp_dir="$(mktemp -d)"
trap 'rm -rf "$temp_dir"' EXIT
shopt -s nullglob
for source in assets/glb/q-*.glb; do
    output="$temp_dir/$(basename "$source")"
    gltf-transform dequantize "$source" "$output"
    mv "$output" "$source"
done
