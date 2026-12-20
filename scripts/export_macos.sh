#!/bin/zsh
# Exporta o app do macOS (assinatura ad-hoc) em build/macos/Combatentes.zip.
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-$HOME/Downloads/Godot.app/Contents/MacOS/Godot}
mkdir -p build/macos
rm -f build/macos/Combatentes.zip
"$GODOT" --headless --path . --export-release "macOS" build/macos/Combatentes.zip
