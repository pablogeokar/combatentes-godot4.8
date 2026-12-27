// Adversário automático para testes manuais e do cliente Godot.
// Uso: npx tsx test/bot.ts [url] [moves]  (entra na fila, confirma o setup e joga o primeiro lance válido)
import { Board } from '../src/game/board.js';
import { type Team } from '../src/game/types.js';

const base = process.argv[2] ?? 'http://127.0.0.1:3100';
const maxMoves = Number(process.argv[3] ?? 1000);
const name = `bot_${Math.random().toString(36).slice(2, 8)}`;

const res = await fetch(`${base}/auth/register`, {
  method: 'POST',
  headers: { 'content-type': 'application/json' },
  body: JSON.stringify({ username: name, password: 'senha-do-bot-1' }),
});
const { token } = (await res.json()) as { token: string };
const ws = new WebSocket(`${base.replace('http', 'ws')}/ws?token=${token}`);
let played = 0;
let lastPly = -1;

ws.onopen = () => ws.send(JSON.stringify({ type: 'queue_join' }));
ws.onmessage = (e) => {
  const msg = JSON.parse(String(e.data));
  if (msg.type === 'setup_exchange' && process.argv.includes('--progress')) {
    // Mirror the gesture on our two occupied squares, without any piece data.
    return ws.send(JSON.stringify({ type: 'setup_progress', matchId: msg.matchId,
      cells: [60, 61], exchange: [{ x: 0, y: 6 }, { x: 1, y: 6 }] }));
  }
  if (msg.type !== 'state') return;
  const v = msg.view;
  // In the end-to-end test, acknowledge each placement by changing our visible squares.
  if (process.argv.includes('--progress') && v.phase === 'setup' && !v.ready.self) {
    const rival = v.board.slice(0, 40).filter(Boolean);
    if (rival.some((piece: { type?: number }) => piece.type !== undefined)) throw new Error('Patente exposta');
    if (rival.length < 40) {
      const cells = rival.length === 0 ? [] : rival.length === 1 ? (v.board[0] ? [99] : [94]) : [60, 61];
      return ws.send(JSON.stringify({ type: 'setup_progress', matchId: msg.matchId, cells }));
    }
  }
  if (v.phase === 'setup' && !v.ready.self) return void ws.send(JSON.stringify({ type: 'setup_ready' }));
  if (v.phase === 'finished') {
    console.log('bot: fim', v.winner, v.reason);
    process.exit(0);
  }
  if (v.phase !== 'playing' || v.turn !== v.team || v.ply === lastPly || played >= maxMoves) return;
  lastPly = v.ply;
  const board = new Board();
  v.board.forEach((c: { id: number; team: Team; type?: number } | null, i: number) => {
    if (c) board.set({ x: i % 10, y: Math.floor(i / 10) }, { id: c.id, team: c.team, type: c.type ?? 1 });
  });
  for (const { pos, piece } of board.pieces()) {
    if (piece.team !== v.team) continue;
    const to = board.validMoves(pos)[0];
    if (to) {
      played++;
      return void ws.send(JSON.stringify({ type: 'move', from: pos, to }));
    }
  }
};
ws.onclose = () => process.exit(0);
