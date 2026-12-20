#!/bin/zsh
# Gera o projeto Xcode do iOS em build/ios. Depois: open build/ios/Combatentes.xcodeproj
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-$HOME/Downloads/Godot.app/Contents/MacOS/Godot}
mkdir -p build/ios
"$GODOT" --headless --path . --export-debug "iOS" build/ios/Combatentes.xcodeproj
echo "Pronto: open build/ios/Combatentes.xcodeproj"
