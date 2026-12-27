#!/bin/zsh
# Teste e2e: servidor real (porta 3100) + bot + cliente Godot headless.
# Requer o Postgres local rodando e GODOT apontando para o executável.
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-$HOME/Downloads/Godot.app/Contents/MacOS/Godot}
(cd server && PORT=3100 HOST=127.0.0.1 npx tsx src/server.ts > /tmp/combatentes-server.log 2>&1 &)
trap 'pkill -f "tsx src/server.ts" || true; pkill -f "test/bot.ts" || true' EXIT
for i in {1..40}; do curl -sf http://127.0.0.1:3100/health >/dev/null && break; sleep 0.25; done
(cd server && npx tsx test/bot.ts http://127.0.0.1:3100 1000 --progress > /tmp/combatentes-bot.log 2>&1 &)
sleep 1.5
$GODOT --headless --path . -s res://tests/test_online.gd
