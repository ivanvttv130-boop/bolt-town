#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-/workspace/tools/bin/godot}"
if ! command -v "$GODOT_BIN" >/dev/null 2>&1; then
  GODOT_BIN="godot"
fi

EXTRA_ARGS=()
if [ "$#" -gt 0 ] && [ -n "$1" ]; then
  EXTRA_ARGS+=("-gselect=$1")
fi

"$GODOT_BIN" --headless --path "$PROJECT_DIR" -s addons/gut/gut_cmdln.gd -gexit "${EXTRA_ARGS[@]}"
