#!/bin/zsh
# Exporta o Web em build/web e (com "serve") abre em http://localhost:8060.
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-$HOME/Downloads/Godot.app/Contents/MacOS/Godot}
mkdir -p build/web
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
[[ "$1" == "serve" ]] && { echo "http://localhost:8060"\; python3 -m http.server 8060 --directory build/web; }
