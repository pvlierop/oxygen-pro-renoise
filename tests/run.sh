#!/usr/bin/env bash
# All checks for the Oxygen Pro 49 tool:
#   1. syntax of main.lua (Lua 5.1, like Renoise)
#   2. no accidental global variables in main.lua
#   3. the tests in tests/test_*.lua (mock Renoise)
#
# Usage:  tests/run.sh            (from the tool folder, or any folder)
#         tests/run.sh scene      (only test files matching "scene")
set -euo pipefail

TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MAIN="$TOOL_DIR/main.lua"

LUAC="$(command -v luac5.1 || command -v luac || true)"
LUA="$(command -v luajit || command -v lua5.1 || true)"
if [[ -z "$LUA" ]]; then
  echo "need luajit or lua5.1 to run the tests" >&2
  exit 1
fi

if [[ -n "$LUAC" ]]; then
  echo "== syntax"
  "$LUAC" -p "$MAIN"
  echo "   ok"

  echo "== globals"
  # globals main.lua may use: Lua's own and Renoise's
  allowed="io ipairs math next os pairs pcall print renoise table tostring type"
  used="$("$LUAC" -l -p "$MAIN" | grep -E '[GS]ETGLOBAL' | awk '{print $NF}' | sort -u)"
  unexpected=""
  for name in $used; do
    [[ " $allowed " == *" $name "* ]] || unexpected="$unexpected $name"
  done
  if [[ -n "$unexpected" ]]; then
    echo "   unexpected globals:$unexpected (missing 'local'?)" >&2
    exit 1
  fi
  echo "   ok"
else
  echo "== syntax / globals: skipped (no luac5.1)"
fi

echo "== tests"
"$LUA" "$TOOL_DIR/tests/run.lua" "$@"
