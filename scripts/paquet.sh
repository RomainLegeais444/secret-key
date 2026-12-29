#!/bin/bash
# Fabrique les fichiers à télécharger dans build/telechargement : Secret-Key.dmg et Secret-Key.zip.
# Marche sur tous les Mac (puce Apple et Intel).
set -euo pipefail
cd "$(dirname "$0")/.."
scripts/bundle.sh release universel
app="build/Secret Key.app"
codesign --verify --deep --strict "$app"
for programme in Coffre cle; do
  puces="$(lipo -archs "$app/Contents/MacOS/$programme")"
  [[ "$puces" == *arm64* && "$puces" == *x86_64* ]] || { echo "$programme : puces manquantes ($puces)"; exit 1; }
done
sortie="build/telechargement"
rm -rf "$sortie" build/dmg
mkdir -p "$sortie" build/dmg
ditto -c -k --keepParent "$app" "$sortie/Secret-Key.zip"
ditto "$app" "build/dmg/Secret Key.app"
ln -s /Applications build/dmg/Applications
hdiutil create -quiet -volname "Secret Key" -srcfolder build/dmg -format UDZO "$sortie/Secret-Key.dmg"
rm -rf build/dmg "$app"
ls -lh "$sortie"
