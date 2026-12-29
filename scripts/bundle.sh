#!/bin/bash
# Assemble build/Secret Key.app : l'appli et la commande cle dans MacOS, signature ad hoc.
# Usage : scripts/bundle.sh [debug|release]
set -euo pipefail
cd "$(dirname "$0")/.."
config="${1:-release}"
swift build -c "$config" --product Coffre
swift build -c "$config" --product cle
app="build/Secret Key.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources-Info.plist "$app/Contents/Info.plist"
cp ".build/$config/Coffre" "$app/Contents/MacOS/Coffre"
cp ".build/$config/cle" "$app/Contents/MacOS/cle"
cp Resources-AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
# Icône moderne : reste jaune quand le Mac est réglé sur les icônes sombres. Refaite depuis AppIcon.icon :
# xcrun actool AppIcon.icon --compile <dossier> --platform macosx --minimum-deployment-target 14.0 \
#   --app-icon AppIcon --output-partial-info-plist <dossier>/p.plist
cp Resources-Assets.car "$app/Contents/Resources/Assets.car"
codesign --force --sign - "$app"
echo "$app"
