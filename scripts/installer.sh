#!/bin/bash
# Fabrique la version livrée, l'installe et contrôle que l'icône installée est bien celle du dépôt.
# Usage : scripts/installer.sh [dossier] (par défaut ~/Applications)
set -euo pipefail
cd "$(dirname "$0")/.."
dossier="${1:-$HOME/Applications}"
scripts/bundle.sh release
app="$dossier/Secret Key.app"
rm -rf "$app"
# Déplacée, pas copiée : une seule Secret Key sur le Mac.
mv "build/Secret Key.app" "$app"
cmp Resources-AppIcon.icns "$app/Contents/Resources/AppIcon.icns"
cmp Resources-Assets.car "$app/Contents/Resources/Assets.car"
codesign --verify --deep --strict "$app"
mkdir -p "$HOME/.local/bin"
ln -sfn "$app/Contents/MacOS/cle" "$HOME/.local/bin/cle"
touch "$app"
echo "Installée : $app"
