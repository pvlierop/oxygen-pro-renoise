#!/usr/bin/env bash
# Build the Renoise tool package: dist/<Id>_V<Version>.xrnx
# An .xrnx file is a zip with manifest.xml and main.lua at its root, and the modules in oxygen_pro/. Tests,
# the build script and machine-specific files (log, preferences) stay out.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

id="$(sed -n 's:.*<Id>\(.*\)</Id>.*:\1:p' manifest.xml)"
version="$(sed -n 's:.*<Version>\(.*\)</Version>.*:\1:p' manifest.xml)"
if [[ -z "$id" || -z "$version" ]]; then
  echo "could not read Id and Version from manifest.xml" >&2
  exit 1
fi

# the checks must pass first
tests/run.sh >/dev/null

out="dist/${id}_V${version}.xrnx"
mkdir -p dist
rm -f "$out"
zip -q "$out" main.lua oxygen_pro/*.lua manifest.xml README.md LICENSE CHANGELOG.md docs/*.md docs/img/*.svg docs/img/*.png docs/img/*.jpg
echo "built $out"
unzip -l "$out"
