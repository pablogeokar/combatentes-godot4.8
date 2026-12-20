import { COUNTS, PIECE, PIECE_NAMES, rankOf, type CombatResult, type Piece, type Pos, type Team, type Winner } from './types.js';

export const SIZE = 10;
const DIRECTIONS: Pos[] = [{ x: -1, y: 0 }, { x: 1, y: 0 }, { x: 0, y: -1 }, { x: 0, y: 1 }];
const FIRST_ROW: Record<Team, number> = { blue: 6, red: 0 };

export const inBounds = (p: Pos) => Number.isInteger(p.x) && Number.isInteger(p.y) && p.x >= 0 && p.x < SIZE && p.y >= 0 && p.y < SIZE;
export const isLake = (p: Pos) => (p.y === 4 || p.y === 5) && [2, 3, 6, 7].includes(p.x);
export const inZone = (team: Team, p: Pos) => p.y >= FIRST_ROW[team] && p.y < FIRST_ROW[team] + 4 && p.x >= 0 && p.x < SIZE;
const idx = (p: Pos) => p.y * SIZE + p.x;

/** Lógica pura do tabuleiro: porta de core/board_logic.gd. */
export class Board {
  readonly cells: (Piece | null)[] = Array.from({ length: SIZE * SIZE }, () => null);
  constructor(public scoutLongAttack = true) {}

  get(p: Pos): Piece | null {
    return inBounds(p) ? (this.cells[idx(p)] ?? null) : null;
  }
  set(p: Pos, piece: Piece | null) {
    this.cells[idx(p)] = piece;
  }
  pieces(): { pos: Pos; piece: Piece }[] {
    const out: { pos: Pos; piece: Piece }[] = [];
    this.cells.forEach((piece, i) => {
      if (piece) out.push({ pos: { x: i % SIZE, y: Math.floor(i / SIZE) }, piece });
    });
    return out;
  }

  /** Coloca o exército em `layout` (40 fichas, ordem = posição na zona, linha a linha). */
  place(team: Team, layout: Piece[]) {
    for (const { pos, piece } of this.pieces()) if (piece.team === team) this.set(pos, null);
    layout.forEach((piece, i) => this.set({ x: i % SIZE, y: FIRST_ROW[team] + Math.floor(i / SIZE) }, piece));
  }

  /** Lista de fichas de `team` em ordem de posição na zona. */
  layoutOf(team: Team): Piece[] {
    const out: Piece[] = [];
    for (let y = FIRST_ROW[team]; y < FIRST_ROW[team] + 4; y++)
      for (let x = 0; x < SIZE; x++) {
        const p = this.get({ x, y });
        if (p) out.push(p);
      }
    return out;
  }

  validMoves(from: Pos): Pos[] {
    const piece = this.get(from);
    if (!piece || rankOf(piece.type) <= 0 || isLake(from)) return [];
    const moves: Pos[] = [];
    for (const d of DIRECTIONS) {
      let pos = { x: from.x + d.x, y: from.y + d.y };
      const adjacent = { ...pos };
      while (inBounds(pos) && !isLake(pos)) {
        const occupant = this.get(pos);
        if (occupant) {
          if (occupant.team !== piece.team && (this.scoutLongAttack || (pos.x === adjacent.x && pos.y === adjacent.y))) moves.push({ ...pos });
          break;
        }
        moves.push({ ...pos });
        if (piece.type !== PIECE.SCOUT) break;
        pos = { x: pos.x + d.x, y: pos.y + d.y };
      }
    }
    return moves;
  }

  isValidMove(from: Pos, to: Pos): boolean {
    return this.validMoves(from).some((m) => m.x === to.x && m.y === to.y);
  }

  canMove(team: Team): boolean {
    return this.pieces().some(({ pos, piece }) => piece.team === team && this.validMoves(pos).length > 0);
  }

  resolveCombat(attacker: Piece, defender: Piece): CombatResult {
    const flag = defender.type === PIECE.FLAG;
    const bomb = defender.type === PIECE.BOMB;
    const disarm = bomb && attacker.type === PIECE.MINER;
    const ambush = attacker.type === PIECE.SPY && defender.type === PIECE.MARSHAL;
    const tie = rankOf(attacker.type) === rankOf(defender.type);
    const won = disarm || ambush || (!bomb && rankOf(attacker.type) > rankOf(defender.type));
    const winner = won ? attacker : defender;
    let message = `${PIECE_NAMES[winner.type]!.toUpperCase()} VENCEU`;
    if (flag) message = 'BANDEIRA CAPTURADA!';
    else if (bomb) message = disarm ? 'BOMBA DESARMADA!' : 'BOMBA EXPLODIU!';
    else if (ambush) message = 'ESPIÃO EMBOSCOU O MARECHAL!';
    else if (tie) message = 'EMPATE • AMBOS CAÍRAM';
    return {
      winner: tie ? null : winner,
      loser: tie ? null : won ? defender : attacker,
      tie, flagCaptured: flag, bombDisarmed: disarm, message,
    };
  }

  applyMove(from: Pos, to: Pos, result: CombatResult | null) {
    const attacker = this.get(from)!;
    this.set(from, null);
    if (!result) return this.set(to, attacker);
    this.set(to, result.tie ? null : result.winner);
  }

  /** Retorna o vencedor ou null se a partida continua. */
  checkGameOver(): Winner | null {
    const flags = { blue: false, red: false };
    for (const { piece } of this.pieces()) if (piece.type === PIECE.FLAG) flags[piece.team] = true;
    if (!flags.blue || !flags.red) return flags.blue ? 'blue' : flags.red ? 'red' : 'draw';
    const blue = this.canMove('blue');
    const red = this.canMove('red');
    if (blue && red) return null;
    return blue ? 'blue' : red ? 'red' : 'draw';
  }
}

/** Gera as 40 fichas de um exército embaralhadas, garantindo ao menos uma jogada. */
export function randomArmy(team: Team, rng: () => number = Math.random): Piece[] {
  const base: Piece[] = [];
  const offset = team === 'blue' ? 0 : 40;
  for (let type = 1; type <= 12; type++) for (let i = 0; i < COUNTS[type]!; i++) base.push({ id: offset + base.length, team, type });
  for (;;) {
    const army = [...base];
    for (let i = army.length - 1; i > 0; i--) {
      const j = Math.floor(rng() * (i + 1));
      [army[i], army[j]] = [army[j]!, army[i]!];
    }
    const probe = new Board();
    probe.place(team, army);
    if (probe.canMove(team)) return army;
  }
}
