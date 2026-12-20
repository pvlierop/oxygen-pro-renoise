#!/usr/bin/env bash
# All checks for the Oxygen Pro 49 tool:
#   1. syntax of main.lua and oxygen_pro/*.lua (Lua 5.1, like Renoise)
#   2. no accidental global variables in main.lua and oxygen_pro/*.lua
#   3. manifest.xml (required tags, categories, images)
#   4. the links in README.md and docs/*.md
#   5. the tests in tests/test_*.lua (mock Renoise)
#
# Usage:  tests/run.sh            (from the tool folder, or any folder)
#         tests/run.sh scene      (only test files matching "scene")
set -euo pipefail

TOOL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FILES=("$TOOL_DIR/main.lua" "$TOOL_DIR"/oxygen_pro/*.lua)

LUAC="$(command -v luac5.1 || command -v luac || true)"
LUA="$(command -v luajit || command -v lua5.1 || true)"
if [[ -z "$LUA" ]]; then
  echo "need luajit or lua5.1 to run the tests" >&2
  exit 1
fi

if [[ -n "$LUAC" ]]; then
  echo "== syntax"
  "$LUAC" -p "${FILES[@]}"
  echo "   ok"

  echo "== globals"
  # globals main.lua may use: Lua's own and Renoise's
  allowed="io ipairs math next os package pairs pcall print renoise require table tostring type"
  used="$("$LUAC" -l -p "${FILES[@]}" | grep -E '[GS]ETGLOBAL' | awk '{print $NF}' | sort -u)"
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

echo "== manifest"
"$LUA" "$TOOL_DIR/tests/check_manifest.lua" "$TOOL_DIR"

echo "== docs links"
"$LUA" "$TOOL_DIR/tests/check_docs.lua" "$TOOL_DIR"

echo "== tests"
"$LUA" "$TOOL_DIR/tests/run.lua" "$@"
