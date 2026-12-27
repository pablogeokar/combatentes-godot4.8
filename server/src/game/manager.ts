import { randomInt } from 'node:crypto';
import { z } from 'zod';
import type { Repo } from '../db/repo.js';
import { GameError, Match, type MoveRecord } from './match.js';
import type { Team } from './types.js';

export interface Conn {
  send(message: unknown): void;
  close(): void;
}

const pos = z.object({ x: z.number().int(), y: z.number().int() });
export const clientMessage = z.discriminatedUnion('type', [
  z.object({ type: z.literal('queue_join') }),
  z.object({ type: z.literal('queue_leave') }),
  z.object({ type: z.literal('room_create') }),
  z.object({ type: z.literal('room_join'), code: z.string().min(1).max(10) }),
  z.object({ type: z.literal('room_cancel') }),
  z.object({
    type: z.literal('setup_progress'), matchId: z.string(),
    cells: z.array(z.number().int().min(0).max(99)).max(40),
    exchange: z.tuple([pos, pos]).optional(),
  }),
  z.object({ type: z.literal('setup_shuffle') }),
  z.object({ type: z.literal('setup_swap'), a: pos, b: pos }),
  z.object({ type: z.literal('setup_ready') }),
  z.object({ type: z.literal('move'), from: pos, to: pos }),
  z.object({ type: z.literal('resign') }),
  z.object({ type: z.literal('sync') }),
]);
export type ClientMessage = z.infer<typeof clientMessage>;

interface Player {
  id: string;
  username: string;
}

interface Live {
  id: string;
  match: Match;
  players: Record<Team, Player>;
  timers: Partial<Record<Team, NodeJS.Timeout>>;
  /** Serializa as escritas no banco na ordem em que ocorreram. */
  chain: Promise<void>;
}

export interface ManagerOptions {
  repo: Repo;
  scoutLongAttack: boolean;
  reconnectTimeoutMs: number;
  log?: { error: (...args: unknown[]) => void };
}

const CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

export class GameManager {
  private conns = new Map<string, Conn>();
  private byUser = new Map<string, Live>();
  private queue: Player[] = [];
  private rooms = new Map<string, Player>();

  constructor(private opts: ManagerOptions) {}

  /** Retoma partidas em andamento após reinício do servidor. */
  async recover() {
    await this.opts.repo.abandonSetupMatches();
    for (const { match: row, moves } of await this.opts.repo.loadPlayingMatches()) {
      if (!row.blueUserId || !row.redUserId || !row.blueSetup || !row.redSetup) continue;
      const [blue, red] = await Promise.all([this.opts.repo.findUserById(row.blueUserId), this.opts.repo.findUserById(row.redUserId)]);
      if (!blue || !red) continue;
      const match = Match.restore(
        { blue: row.blueSetup, red: row.redSetup },
        moves.map((m) => ({ team: m.team, from: { x: m.fromX, y: m.fromY }, to: { x: m.toX, y: m.toY } })),
        this.opts.scoutLongAttack,
      );
      const live = this.register(row.id, match, { blue: { id: blue.id, username: blue.username }, red: { id: red.id, username: red.username } });
      // Se nenhum dos dois voltar a tempo, o primeiro prazo expirado perde.
      for (const team of ['blue', 'red'] as Team[]) this.startTimer(live, team);
    }
  }

  // ---- conexões ----

  connect(player: Player, conn: Conn) {
    this.conns.get(player.id)?.close();
    this.conns.set(player.id, conn);
    conn.send({ type: 'hello', user: player, rules: { scoutLongAttack: this.opts.scoutLongAttack } });
    const live = this.byUser.get(player.id);
    if (live) {
      const team = this.teamOf(live, player.id);
      clearTimeout(live.timers[team]);
      delete live.timers[team];
      this.sendState(live, team);
      this.sendTo(live.players[this.opponent(team)].id, { type: 'opponent_connection', connected: true });
    }
  }

  disconnect(playerId: string, conn: Conn) {
    if (this.conns.get(playerId) !== conn) return; // já substituída por uma conexão mais nova
    this.conns.delete(playerId);
    this.queue = this.queue.filter((p) => p.id !== playerId);
    for (const [code, host] of this.rooms) if (host.id === playerId) this.rooms.delete(code);
    const live = this.byUser.get(playerId);
    if (live && live.match.phase !== 'finished') {
      const team = this.teamOf(live, playerId);
      this.startTimer(live, team);
      this.sendTo(live.players[this.opponent(team)].id, { type: 'opponent_connection', connected: false, timeoutSeconds: this.opts.reconnectTimeoutMs / 1000 });
    }
  }

  // ---- mensagens ----

  async handle(player: Player, msg: ClientMessage) {
    try {
      await this.dispatch(player, msg);
    } catch (e) {
      if (e instanceof GameError) this.sendTo(player.id, { type: 'error', code: e.code, message: e.message });
      else {
        this.opts.log?.error(e);
        this.sendTo(player.id, { type: 'error', code: 'internal', message: 'Erro interno.' });
      }
    }
  }

  private async dispatch(player: Player, msg: ClientMessage) {
    const live = this.byUser.get(player.id);
    switch (msg.type) {
      case 'queue_join': {
        this.assertFree(player);
        if (!this.queue.some((p) => p.id === player.id)) this.queue.push(player);
        this.sendTo(player.id, { type: 'queue', status: 'waiting' });
        const [a, b] = this.queue;
        if (a && b) {
          this.queue.splice(0, 2);
          await this.pair(a, b, null);
        }
        return;
      }
      case 'queue_leave':
        this.queue = this.queue.filter((p) => p.id !== player.id);
        return this.sendTo(player.id, { type: 'queue', status: 'left' });
      case 'room_create': {
        this.assertFree(player);
        for (const [code, host] of this.rooms) if (host.id === player.id) this.rooms.delete(code);
        let code: string;
        do code = Array.from({ length: 5 }, () => CODE_ALPHABET[randomInt(CODE_ALPHABET.length)]).join('');
        while (this.rooms.has(code));
        this.rooms.set(code, player);
        return this.sendTo(player.id, { type: 'room', code });
      }
      case 'room_cancel':
        for (const [code, host] of this.rooms) if (host.id === player.id) this.rooms.delete(code);
        return this.sendTo(player.id, { type: 'room', code: null });
      case 'room_join': {
        this.assertFree(player);
        const code = msg.code.toUpperCase();
        const host = this.rooms.get(code);
        if (!host) throw new GameError('room_not_found', 'Sala não encontrada.');
        if (host.id === player.id) throw new GameError('own_room', 'Você não pode entrar na sua própria sala.');
        this.rooms.delete(code);
        return this.pair(host, player, code);
      }
      case 'sync': {
        if (live) this.sendState(live, this.teamOf(live, player.id));
        return;
      }
    }

    if (!live) throw new GameError('no_match', 'Você não está em uma partida.');
    const team = this.teamOf(live, player.id);
    const { match } = live;

    switch (msg.type) {
      case 'setup_progress':
        if (msg.matchId !== live.id) return;
        if (match.updateProgress(team, msg.cells)) return this.sendState(live, this.opponent(team));
        if (msg.exchange) {
          const [a, b] = msg.exchange;
          match.validateExchange(team, a, b);
          this.sendTo(live.players[this.opponent(team)].id, { type: 'setup_exchange', matchId: live.id, a, b });
        }
        return;
      case 'setup_shuffle':
        match.shuffle(team);
        return this.sendState(live, team);
      case 'setup_swap':
        match.swap(team, msg.a, msg.b);
        return this.sendState(live, team);
      case 'setup_ready': {
        const started = match.setReady(team);
        if (started) {
          this.persist(live, () => this.opts.repo.startMatch(live.id, match.setupOf('blue'), match.setupOf('red')));
          this.broadcastState(live);
        } else {
          this.broadcastState(live);
        }
        return;
      }
      case 'move': {
        const record = match.move(team, msg.from, msg.to);
        this.persist(live, () => this.opts.repo.insertMove(live.id, record));
        this.broadcastMove(live, record);
        if (match.phase === 'finished') this.onFinished(live);
        return;
      }
      case 'resign':
        match.resign(team);
        this.onFinished(live);
        return;
    }
  }

  // ---- internos ----

  private assertFree(player: Player) {
    if (this.byUser.has(player.id)) throw new GameError('already_in_match', 'Você já está em uma partida.');
  }

  private async pair(first: Player, second: Player, roomCode: string | null) {
    const id = await this.opts.repo.createMatch(first.id, second.id, roomCode);
    const match = new Match(this.opts.scoutLongAttack);
    const live = this.register(id, match, { blue: first, red: second });
    this.broadcastState(live);
  }

  private register(id: string, match: Match, players: Record<Team, Player>): Live {
    const live: Live = { id, match, players, timers: {}, chain: Promise.resolve() };
    this.byUser.set(players.blue.id, live);
    this.byUser.set(players.red.id, live);
    return live;
  }

  private teamOf(live: Live, userId: string): Team {
    return live.players.blue.id === userId ? 'blue' : 'red';
  }
  private opponent(team: Team): Team {
    return team === 'blue' ? 'red' : 'blue';
  }

  private startTimer(live: Live, team: Team) {
    clearTimeout(live.timers[team]);
    live.timers[team] = setTimeout(() => {
      if (live.match.phase === 'finished') return;
      live.match.abandon(team);
      this.onFinished(live);
    }, this.opts.reconnectTimeoutMs);
  }

  private onFinished(live: Live) {
    const { winner, reason } = live.match;
    if (winner && reason) this.persist(live, () => this.opts.repo.finishMatch(live.id, winner, reason));
    for (const t of Object.values(live.timers)) clearTimeout(t);
    live.timers = {};
    this.broadcastState(live);
    this.byUser.delete(live.players.blue.id);
    this.byUser.delete(live.players.red.id);
  }

  private persist(live: Live, job: () => Promise<unknown>) {
    live.chain = live.chain.then(async () => {
      try {
        await job();
      } catch (e) {
        this.opts.log?.error(e);
      }
    });
  }

  /** Aguarda as gravações pendentes (usado em testes e no desligamento). */
  async flush() {
    await Promise.all([...new Set(this.byUser.values())].map((l) => l.chain));
  }

  private sendTo(userId: string, message: unknown) {
    this.conns.get(userId)?.send(message);
  }

  private stateMessage(live: Live, team: Team) {
    const opp = live.players[this.opponent(team)];
    return { type: 'state', matchId: live.id, opponent: { ...opp, connected: this.conns.has(opp.id) }, view: live.match.viewFor(team) };
  }
  private sendState(live: Live, team: Team) {
    this.sendTo(live.players[team].id, this.stateMessage(live, team));
  }
  private broadcastState(live: Live) {
    this.sendState(live, 'blue');
    this.sendState(live, 'red');
  }
  private broadcastMove(live: Live, move: MoveRecord) {
    for (const team of ['blue', 'red'] as Team[]) {
      this.sendTo(live.players[team].id, { type: 'move', move });
      this.sendState(live, team);
    }
  }
}
