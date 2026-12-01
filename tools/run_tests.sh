#!/usr/bin/env bash
# Run all GUT tests headless. Usage: tools/run_tests.sh [extra gut args]
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
# Refresh the global class cache (needed on a fresh checkout for class_name scripts).
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit "$@"
