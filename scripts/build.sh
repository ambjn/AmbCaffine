#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release -debug-info-format none "$@"
bin=$(swift build -c release --show-bin-path "$@")
app="$PWD/AmbCaffine.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Info.plist "$app/Contents/"
# Replace the executable without modifying pages mapped by a running copy.
cp "$bin/AmbCaffine" "$app/Contents/MacOS/AmbCaffine.new"
mv -f "$app/Contents/MacOS/AmbCaffine.new" "$app/Contents/MacOS/AmbCaffine"
swift scripts/Icon.swift "$app/Contents/Resources/AmbCaffine.icns"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
echo "Built $app"
