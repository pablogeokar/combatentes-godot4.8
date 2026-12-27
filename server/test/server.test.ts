import type { AddressInfo } from 'node:net';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { buildApp } from '../src/app.js';
import { config } from '../src/config.js';
import { createDb } from '../src/db/index.js';
import { runMigrations } from '../src/db/migrate.js';
import { createRepo } from '../src/db/repo.js';
import { GameManager } from '../src/game/manager.js';

type Msg = Record<string, any>;
const { db, pool } = createDb();
const repo = createRepo(db);
const manager = new GameManager({ repo, scoutLongAttack: true, reconnectTimeoutMs: 60_000, log: console });
let app: Awaited<ReturnType<typeof buildApp>>;
let base: string;

class Client {
  inbox: Msg[] = [];
  private ws!: WebSocket;
  constructor(public token: string) {}
  async open() {
    this.ws = new WebSocket(`${base.replace('http', 'ws')}/ws?token=${this.token}`);
    this.ws.onmessage = (e) => this.inbox.push(JSON.parse(String(e.data)));
    await new Promise((r) => (this.ws.onopen = r));
  }
  send(m: Msg) {
    this.ws.send(JSON.stringify(m));
  }
  async next(pred: (m: Msg) => boolean, ms = 3000): Promise<Msg> {
    const end = Date.now() + ms;
    while (Date.now() < end) {
      const i = this.inbox.findIndex(pred);
      if (i >= 0) return this.inbox.splice(i, 1)[0]!;
      await new Promise((r) => setTimeout(r, 10));
    }
    throw new Error('timeout; inbox=' + JSON.stringify(this.inbox.map((m) => m.type)));
  }
  close() {
    this.ws.close();
  }
}

async function register(name: string) {
  const res = await app.inject({ method: 'POST', url: '/auth/register', payload: { username: name, password: 'senha-segura-1' } });
  expect(res.statusCode).toBe(201);
  return res.json().token as string;
}

beforeAll(async () => {
  await runMigrations(db);
  app = await buildApp({ repo, manager, jwtSecret: config.JWT_SECRET });
  await app.listen({ port: 0, host: '127.0.0.1' });
  base = `http://127.0.0.1:${(app.server.address() as AddressInfo).port}`;
});
afterAll(async () => {
  await app.close();
  await pool.end();
});

describe('servidor', () => {
  const suffix = Math.random().toString(36).slice(2, 8);

  it('registra, rejeita duplicado e faz login', async () => {
    await register(`dup_${suffix}`);
    const again = await app.inject({ method: 'POST', url: '/auth/register', payload: { username: `dup_${suffix}`, password: 'senha-segura-1' } });
    expect(again.statusCode).toBe(409);
    const bad = await app.inject({ method: 'POST', url: '/auth/login', payload: { username: `dup_${suffix}`, password: 'errada-errada' } });
    expect(bad.statusCode).toBe(401);
    const ok = await app.inject({ method: 'POST', url: '/auth/login', payload: { username: `dup_${suffix}`, password: 'senha-segura-1' } });
    expect(ok.statusCode).toBe(200);
  });

  it('rejeita websocket sem token', async () => {
    const ws = new WebSocket(`${base.replace('http', 'ws')}/ws?token=x`);
    const code = await new Promise((r) => (ws.onclose = (e) => r(e.code)));
    expect(code).toBe(4401);
  });

  it('pareia dois jogadores, joga um lance, desiste e persiste', async () => {
    const a = new Client(await register(`a_${suffix}`));
    const b = new Client(await register(`b_${suffix}`));
    await a.open();
    await b.open();
    a.send({ type: 'queue_join' });
    await a.next((m) => m.type === 'queue');
    b.send({ type: 'queue_join' });

    const sa = await a.next((m) => m.type === 'state');
    const sb = await b.next((m) => m.type === 'state');
    expect(sa.view.team).toBe('blue');
    expect(sb.view.team).toBe('red');
    expect(sa.view.phase).toBe('setup');
    expect(sa.view.board.slice(0, 40).every((c: unknown) => c === null)).toBe(true);
    expect(sb.view.board.slice(60).every((c: unknown) => c === null)).toBe(true);
    const progress = { type: 'setup_progress', matchId: sa.matchId };
    a.send({ ...progress, cells: [60, 99] });
    const draft = await b.next(m => m.type === 'state');
    expect(draft.view.board.slice(60).filter(Boolean)).toEqual([{ team: 'blue', id: -61 }, { team: 'blue', id: -100 }]);
    const exchange = [{ x: 0, y: 6 }, { x: 9, y: 9 }];
    a.send({ ...progress, cells: [60, 99], exchange });
    expect(await b.next(m => m.type === 'setup_exchange')).toEqual({
      type: 'setup_exchange', matchId: sa.matchId, a: exchange[0], b: exchange[1],
    });
    a.send({ ...progress, cells: [60, 99], exchange: [exchange[0], { x: 1, y: 6 }] });
    await a.next(m => m.code === 'invalid_swap');
    b.send({ ...progress, cells: [39] });
    expect((await a.next(m => m.type === 'state')).view.board[39]).toEqual({ team: 'red', id: -40 });
    a.send({ ...progress, cells: [39] });
    await a.next(m => m.code === 'invalid_setup');
    a.send({ ...progress, cells: [] });
    expect((await b.next(m => m.type === 'state')).view.board.slice(60).filter(Boolean)).toHaveLength(0);

    a.send({ type: 'move', from: { x: 0, y: 6 }, to: { x: 0, y: 5 } });
    await a.next((m) => m.type === 'error' && m.code === 'wrong_phase');

    a.send({ type: 'setup_ready' });
    await a.next(m => m.view?.ready.self);
    b.send({ ...progress, cells: [3, 7] });
    const waiting = await a.next(m => m.view?.ready.self);
    expect(waiting.view.board.slice(0, 40).filter(Boolean)).toEqual([{ team: 'red', id: -4 }, { team: 'red', id: -8 }]);
    b.send({ type: 'setup_ready' });
    const playing = await a.next((m) => m.type === 'state' && m.view.phase === 'playing');
    expect(playing.view.turn).toBe('blue');

    // acha um lance válido do azul na visão própria
    const cells = playing.view.board as (Msg | null)[];
    let sent = false;
    for (let y = 6; y < 10 && !sent; y++)
      for (let x = 0; x < 10 && !sent; x++) {
        const c = cells[y * 10 + x];
        if (c?.team === 'blue' && y === 6 && cells[5 * 10 + x] === null && ![2, 3, 6, 7].includes(x) && c.type < 11) {
          a.send({ type: 'move', from: { x, y }, to: { x, y: 5 } });
          sent = true;
        }
      }
    if (sent) {
      const mv = await b.next((m) => m.type === 'move');
      expect(mv.move.ply).toBe(0);
      const after = await b.next((m) => m.type === 'state' && m.view.ply === 1);
      expect(after.view.turn).toBe('red');
    }

    b.send({ type: 'move', from: { x: 0, y: 3 }, to: { x: 0, y: 4 } });
    b.send({ type: 'resign' });
    const over = await a.next((m) => m.type === 'state' && m.view.phase === 'finished');
    expect(over.view.winner).toBe('blue');
    expect(over.view.reason).toBe('resign');
    // fim de jogo revela o exército adversário
    expect(over.view.board.filter((c: Msg | null) => c?.team === 'red').every((c: Msg) => typeof c.type === 'number')).toBe(true);

    await manager.flush();
    const token = a.token;
    const list = await app.inject({ method: 'GET', url: '/matches', headers: { authorization: `Bearer ${token}` } });
    expect(list.json().matches[0]).toMatchObject({ id: sa.matchId, status: 'finished', winner: 'blue' });
    const detail = await app.inject({ method: 'GET', url: `/matches/${sa.matchId}`, headers: { authorization: `Bearer ${token}` } });
    expect(detail.statusCode).toBe(200);
    a.close();
    b.close();
  });

  it('sala com código', async () => {
    const a = new Client(await register(`c_${suffix}`));
    const b = new Client(await register(`d_${suffix}`));
    await a.open();
    await b.open();
    a.send({ type: 'room_create' });
    const room = await a.next((m) => m.type === 'room');
    expect(room.code).toHaveLength(5);
    b.send({ type: 'room_join', code: room.code.toLowerCase() });
    expect((await b.next((m) => m.type === 'state')).view.team).toBe('red');
    const initial = await a.next(m => m.type === 'state');
    a.send({ type: 'setup_progress', matchId: initial.matchId, cells: [77] });
    await b.next(m => m.view?.board[77]);
    b.close();
    await a.next(m => m.type === 'opponent_connection' && !m.connected);
    a.send({ type: 'sync' });
    expect((await a.next(m => m.type === 'state')).opponent.connected).toBe(false);
    await b.open();
    const resumed = await b.next(m => m.type === 'state');
    expect(resumed.view.board[77]).toEqual({ id: -78, team: 'blue' });
    await a.next(m => m.type === 'opponent_connection' && m.connected);
    a.send({ type: 'resign' });
    await b.next((m) => m.type === 'state' && m.view.phase === 'finished');
    await manager.flush();
    a.close();
    b.close();
  });
});

it('salva formações nomeadas por conta, valida as peças e exige confirmação para substituir', async () => {
  const suffix = Math.random().toString(36).slice(2, 8);
  const username = 'army_' + suffix;
  const a = await register(username);
  const b = await register('other_' + suffix);
  const cells = [0, 1, 8, 5, 4, 4, 4, 3, 2, 1, 1, 6, 1].flatMap((n, type) => Array(n).fill(type));
  const save = (token: string, name: string, layout = cells, replace = false) =>
    app.inject({ method: 'POST', url: '/formations', headers: { authorization: 'Bearer ' + token }, payload: { name, cells: layout, replace } });
  const list = async (token: string) => (await app.inject({ url: '/formations', headers: { authorization: 'Bearer ' + token } })).json().formations;
  expect((await app.inject({ url: '/formations' })).statusCode).toBe(401);
  expect((await save(a, '  ')).statusCode).toBe(400);
  expect((await save(a, 'Inválida', Array(40).fill(1))).statusCode).toBe(400);
  const blocked = [...cells].reverse();
  [blocked[8], blocked[9], blocked[2], blocked[3]] = [blocked[2], blocked[3], blocked[8], blocked[9]];
  expect((await save(a, 'Bloqueada', blocked)).statusCode).toBe(400);
  expect((await save(a, ' Defesa ')).statusCode).toBe(200);
  expect((await save(a, 'Ataque')).statusCode).toBe(200);
  expect(await list(b)).toEqual([]);
  expect((await save(b, 'Defesa')).statusCode).toBe(200);
  const changed = [...cells];
  [changed[0], changed[1]] = [changed[1], changed[0]];
  expect((await save(a, 'Defesa', changed)).statusCode).toBe(409);
  expect((await save(a, 'Defesa', changed, true)).statusCode).toBe(200);
  const login = await app.inject({ method: 'POST', url: '/auth/login', payload: { username, password: 'senha-segura-1' } });
  expect(await list(login.json().token)).toEqual([{ name: 'Ataque', cells }, { name: 'Defesa', cells: changed }]);
  expect(await list(b)).toEqual([{ name: 'Defesa', cells }]);
  const edit = (token: string, name: string, layout: number[], newName?: string) =>
    app.inject({ method: 'POST', url: '/formations/edit', headers: token ? { authorization: 'Bearer ' + token } : {},
      payload: { action: newName === undefined ? 'delete' : 'rename', name, newName, cells: layout } });
  expect((await edit('', 'Defesa', cells)).statusCode).toBe(401);
  expect((await edit(b, 'Ataque', cells)).statusCode).toBe(412);
  expect((await edit(a, 'Defesa', cells)).statusCode).toBe(412);
  expect((await edit(a, 'Defesa', changed, '  ')).statusCode).toBe(400);
  expect((await edit(a, 'Defesa', changed, 'Ataque')).statusCode).toBe(409);
  expect((await edit(a, 'Defesa', changed, ' Sul ')).statusCode).toBe(200);
  expect(await list(login.json().token)).toEqual([{ name: 'Ataque', cells }, { name: 'Sul', cells: changed }]);
  expect((await edit(a, 'Sul', changed)).statusCode).toBe(200);
  expect(await list(a)).toEqual([{ name: 'Ataque', cells }]);
  expect(await list(b)).toEqual([{ name: 'Defesa', cells }]);
});
