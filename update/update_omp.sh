#!/usr/bin/env bash
set -euo pipefail

# 安装或更新当前用户的 Oh My Pi 独立版，不依赖 Node.js 或 Bun
if (( EUID == 0 )); then
  echo "error: run this script as your normal user without sudo" >&2
  exit 1
fi

export PI_INSTALL_DIR="$HOME/.local/bin"
if [[ -x "$PI_INSTALL_DIR/omp" ]]; then
  # --plugins updates plugins only, so update the binary separately.
  "$PI_INSTALL_DIR/omp" update --stable
  "$PI_INSTALL_DIR/omp" update --plugins
else
  installer="$(mktemp)"
  trap 'rm -f "$installer"' EXIT
  curl -fsSL --retry 3 https://omp.sh/install -o "$installer"
  sh "$installer" --binary
fi
"$PI_INSTALL_DIR/omp" --version
