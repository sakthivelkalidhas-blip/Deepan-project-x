#!/usr/bin/env bash
set -euo pipefail

WORKSPACE="${WORKSPACE:-$(git -C "$(dirname "${BASH_SOURCE[0]}")/.." rev-parse --show-toplevel)}"
GODOT_DIR="${WORKSPACE}/.tools/godot"
USER_BIN="${HOME}/.local/bin"

sudo apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  ca-certificates curl unzip python3 \
  xvfb xauth libx11-6 libxcursor1 libxinerama1 libxrandr2 libxi6 \
  libgl1-mesa-dri libglu1-mesa libasound2t64 libpulse0

mkdir -p "${GODOT_DIR}" "${USER_BIN}"

LATEST_TAG="$(
  curl -fsSL https://api.github.com/repos/godotengine/godot/releases/latest |
    python3 -c 'import json, sys; print(json.load(sys.stdin)["tag_name"])'
)"
ASSET="Godot_v${LATEST_TAG}_linux.x86_64.zip"
URL="https://github.com/godotengine/godot/releases/download/${LATEST_TAG}/${ASSET}"
DOWNLOAD="${GODOT_DIR}/${ASSET}"

curl -fL "${URL}" -o "${DOWNLOAD}"
unzip -o "${DOWNLOAD}" -d "${GODOT_DIR}"
chmod +x "${GODOT_DIR}/Godot_v${LATEST_TAG}_linux.x86_64"
ln -sf "${GODOT_DIR}/Godot_v${LATEST_TAG}_linux.x86_64" "${GODOT_DIR}/godot"
ln -sf "${GODOT_DIR}/godot" "${USER_BIN}/godot"
rm -f "${DOWNLOAD}"

touch "${HOME}/.bashrc"
grep -qxF 'export PATH="$HOME/.local/bin:$PATH"' "${HOME}/.bashrc" ||
  printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "${HOME}/.bashrc"

export PATH="${USER_BIN}:${PATH}"
godot --version

