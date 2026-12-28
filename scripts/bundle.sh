#!/bin/bash
# Assemble build/Liberum Coffre.app : l'appli et la commande cle dans MacOS, signature ad hoc.
# Usage : scripts/bundle.sh [debug|release]
set -euo pipefail
cd "$(dirname "$0")/.."
config="${1:-release}"
swift build -c "$config" --product Coffre
swift build -c "$config" --product cle
app="build/Liberum Coffre.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources-Info.plist "$app/Contents/Info.plist"
cp ".build/$config/Coffre" "$app/Contents/MacOS/Coffre"
cp ".build/$config/cle" "$app/Contents/MacOS/cle"
cp Resources-AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$app"
echo "$app"
