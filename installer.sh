#!/bin/bash
# Installe Secret Key depuis GitHub, sans Xcode ni mot de passe administrateur :
#   curl -fsSL https://raw.githubusercontent.com/RomainLegeais444/secret-key/main/installer.sh | bash
# Tout est dans une fonction : un téléchargement coupé n'exécute rien.
set -euo pipefail

principal() {
  local adresse="${SECRET_KEY_ZIP:-https://github.com/RomainLegeais444/secret-key/releases/latest/download/Secret-Key.zip}"
  local dossier="${SECRET_KEY_DOSSIER:-/Applications}"
  local commandes="${SECRET_KEY_COMMANDES:-$HOME/.local/bin}"

  [ "$(uname)" = "Darwin" ] || { echo "Secret Key est une appli Mac."; exit 1; }
  [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ] || { echo "Il faut macOS 14 ou plus récent."; exit 1; }
  [ -w "$dossier" ] || { dossier="$HOME/Applications"; mkdir -p "$dossier"; }

  temporaire="$(mktemp -d)"
  trap 'rm -rf "$temporaire"' EXIT
  echo "Téléchargement de Secret Key…"
  curl -fsSL "$adresse" -o "$temporaire/Secret-Key.zip"
  ditto -x -k "$temporaire/Secret-Key.zip" "$temporaire"
  codesign --verify --deep --strict "$temporaire/Secret Key.app"

  local app="$dossier/Secret Key.app"
  rm -rf "$app"
  mv "$temporaire/Secret Key.app" "$app"
  mkdir -p "$commandes"
  ln -sfn "$app/Contents/MacOS/cle" "$commandes/cle"

  echo "Installée : $app"
  case ":$PATH:" in
    *":$commandes:"*) echo "La commande cle est prête : cle aide" ;;
    *) echo "Pour utiliser la commande cle, colle cette ligne puis ouvre un nouveau terminal :"
       echo "  echo 'export PATH=\"$commandes:\$PATH\"' >> ~/.zprofile" ;;
  esac
}

principal
