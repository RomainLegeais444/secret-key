#!/bin/bash
# Assemble build/Secret Key.app : l'appli et la commande cle dans MacOS, signature ad hoc.
# Usage : scripts/bundle.sh [debug|release] [universel]
set -euo pipefail
cd "$(dirname "$0")/.."
config="${1:-release}"
puces=()
[ "${2:-}" = "universel" ] && puces=(--arch arm64 --arch x86_64)
swift build -c "$config" ${puces[@]+"${puces[@]}"} --product Coffre
swift build -c "$config" ${puces[@]+"${puces[@]}"} --product cle
produits="$(swift build -c "$config" ${puces[@]+"${puces[@]}"} --show-bin-path)"
app="build/Secret Key.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp Resources-Info.plist "$app/Contents/Info.plist"
cp "$produits/Coffre" "$app/Contents/MacOS/Coffre"
cp "$produits/cle" "$app/Contents/MacOS/cle"
cp Resources-AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
# Icône moderne : reste jaune quand le Mac est réglé sur les icônes sombres. Refaite depuis AppIcon.icon :
# xcrun actool AppIcon.icon --compile <dossier> --platform macosx --minimum-deployment-target 14.0 \
#   --app-icon AppIcon --output-partial-info-plist <dossier>/p.plist
cp Resources-Assets.car "$app/Contents/Resources/Assets.car"
# cle a sa propre signature : elle ne change que si son code change.
codesign --force --sign - --identifier app.secretkey.cle "$app/Contents/MacOS/cle"
codesign --force --sign - "$app"
echo "$app"
