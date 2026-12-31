#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

PATTERN='\b(street rod|streetrod|ford|chevrolet|chevy|pontiac|dodge|plymouth|buick|cadillac|corvette|mustang|camaro|volkswagen|toyota|nissan|datsun)\b'

TARGETS=()
[ -d "$PROJECT_DIR/src" ] && TARGETS+=("$PROJECT_DIR/src")
[ -d "$PROJECT_DIR/assets" ] && TARGETS+=("$PROJECT_DIR/assets")
[ -f "$PROJECT_DIR/project.godot" ] && TARGETS+=("$PROJECT_DIR/project.godot")

if grep -rnEi "$PATTERN" "${TARGETS[@]}" 2>/dev/null; then
  echo "ERROR: Banned name(s) found!" >&2
  exit 1
fi
echo "Name check passed: no banned names found."
exit 0
