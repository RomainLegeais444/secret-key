#!/bin/bash
# Fabrique la version livrée, l'installe et contrôle que l'icône installée est bien celle du dépôt.
# Usage : scripts/installer.sh [dossier] (par défaut /Applications)
set -euo pipefail
cd "$(dirname "$0")/.."
dossier="${1:-/Applications}"
scripts/bundle.sh release
app="$dossier/Secret Key.app"
empreinte() { codesign -dvvv "$1" 2>&1 | grep '^CDHash=' || true; }
avant="$(empreinte "$app/Contents/MacOS/cle")"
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
if [ "$avant" = "$(empreinte "$app/Contents/MacOS/cle")" ]; then
  echo "Accès au Trousseau : inchangé, rien à autoriser."
else
  echo "Accès au Trousseau : cle a changé, macOS redemandera une fois « Toujours autoriser » par clé."
fi
