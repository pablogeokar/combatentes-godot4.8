import { Board, inZone, randomArmy, SIZE } from './board.js';
import { other, type CombatResult, type Piece, type Pos, type Team, type Winner } from './types.js';

export type Phase = 'setup' | 'playing' | 'finished';
export type EndReason = 'flag' | 'no_moves' | 'resign' | 'abandon';
export type Outcome = 'move' | 'attacker_wins' | 'defender_wins' | 'tie';

export class GameError extends Error {
  constructor(public code: string, message: string) {
    super(message);
  }
}

export interface MoveRecord {
  ply: number;
  team: Team;
  from: Pos;
  to: Pos;
  attackerType: number;
  defenderType: number | null;
  outcome: Outcome;
  message: string | null;
}

export interface CellView {
  id: number;
  team: Team;
  /** Presente apenas para peças próprias (ou após o fim da partida). */
  type?: number;
}

export interface MatchView {
  phase: Phase;
  team: Team;
  turn: Team;
  ply: number;
  ready: { self: boolean; opponent: boolean };
  board: (CellView | null)[];
  winner: Winner | null;
  reason: EndReason | null;
}


/** Máquina de estados da partida. Pura (sem I/O): o servidor persiste e transmite. */
export class Match {
  readonly board: Board;
  phase: Phase = 'setup';
  turn: Team = 'blue';
  ply = 0;
  ready: Record<Team, boolean> = { blue: false, red: false };
  winner: Winner | null = null;
  reason: EndReason | null = null;
  readonly moves: MoveRecord[] = [];
  private occupied: Record<Team, Set<number>> = { blue: new Set(), red: new Set() };
  // Internal IDs follow rank order. Opponents only see a token tied to the starting square.
  private publicIds = new Map<number, number>();

  constructor(scoutLongAttack = true, rng: () => number = Math.random) {
    this.board = new Board(scoutLongAttack);
    this.board.place('blue', randomArmy('blue', rng));
    this.board.place('red', randomArmy('red', rng));
    this.rng = rng;
  }
  private rng: () => number;

  private requireSetup(team: Team) {
    if (this.phase !== 'setup') throw new GameError('wrong_phase', 'A fase de posicionamento já terminou.');
    if (this.ready[team]) throw new GameError('already_ready', 'Você já confirmou seu posicionamento.');
  }

  updateProgress(team: Team, cells: number[]) {
    this.requireSetup(team);
    const occupied = new Set(cells);
    if (occupied.size !== cells.length || cells.some(i => !Number.isInteger(i) ||
      !inZone(team, { x: i % SIZE, y: Math.floor(i / SIZE) })))
      throw new GameError('invalid_setup', 'Casas de posicionamento inválidas.');
    if (occupied.size === this.occupied[team].size && cells.every(i => this.occupied[team].has(i))) return false;
    this.occupied[team] = occupied;
    return true;
  }

  validateExchange(team: Team, a: Pos, b: Pos) {
    this.requireSetup(team);
    if ((a.x === b.x && a.y === b.y) ||
        ![a, b].every(p => inZone(team, p) && this.occupied[team].has(p.y * SIZE + p.x)))
      throw new GameError('invalid_swap', 'Escolha duas casas ocupadas da sua zona.');
  }

  private indexStartingSquares() {
    this.board.cells.forEach((piece, i) => {
      if (piece) this.publicIds.set(piece.id, -1 - i);
    });
  }

  shuffle(team: Team) {
    this.requireSetup(team);
    this.board.place(team, randomArmy(team, this.rng));
  }

  swap(team: Team, a: Pos, b: Pos) {
    this.requireSetup(team);
    const pa = this.board.get(a);
    const pb = this.board.get(b);
    if (!pa || !pb || pa.team !== team || pb.team !== team || !inZone(team, a) || !inZone(team, b))
      throw new GameError('invalid_swap', 'Só é possível trocar duas fichas suas.');
    this.board.set(a, pb);
    this.board.set(b, pa);
  }

  /** Confirma o posicionamento. Retorna true se a partida começou. */
  setReady(team: Team): boolean {
    this.requireSetup(team);
    if (!this.board.canMove(team)) throw new GameError('no_exit', 'Seu exército precisa ter ao menos uma jogada válida.');
    this.ready[team] = true;
    if (this.ready.blue && this.ready.red) {
      this.indexStartingSquares();
      this.phase = 'playing';
      this.turn = 'blue';
      return true;
    }
    return false;
  }

  move(team: Team, from: Pos, to: Pos): MoveRecord {
    if (this.phase !== 'playing') throw new GameError('wrong_phase', 'A partida não está em andamento.');
    if (this.turn !== team) throw new GameError('not_your_turn', 'Não é o seu turno.');
    const piece = this.board.get(from);
    if (!piece || piece.team !== team) throw new GameError('invalid_move', 'Não há ficha sua nessa casa.');
    if (!this.board.isValidMove(from, to)) throw new GameError('invalid_move', 'Jogada inválida.');

    const defender = this.board.get(to);
    let result: CombatResult | null = null;
    let outcome: Outcome = 'move';
    if (defender) {
      result = this.board.resolveCombat(piece, defender);
      outcome = result.tie ? 'tie' : result.winner === piece ? 'attacker_wins' : 'defender_wins';
    }
    const record: MoveRecord = {
      ply: this.ply, team, from, to,
      attackerType: piece.type, defenderType: defender?.type ?? null,
      outcome, message: result?.message ?? null,
    };
    this.board.applyMove(from, to, result);
    this.moves.push(record);
    this.ply++;

    const over = this.board.checkGameOver();
    if (over) this.finish(over, result?.flagCaptured ? 'flag' : 'no_moves');
    else this.turn = other(team);
    return record;
  }

  resign(team: Team) {
    if (this.phase === 'finished') return;
    this.finish(other(team), 'resign');
  }

  abandon(team: Team) {
    if (this.phase === 'finished') return;
    this.finish(other(team), 'abandon');
  }

  private finish(winner: Winner, reason: EndReason) {
    this.phase = 'finished';
    this.winner = winner;
    this.reason = reason;
  }

  /** Visão filtrada: nunca expõe as patentes do adversário antes do fim. */
  viewFor(team: Team): MatchView {
    const reveal = this.phase === 'finished';
    const board = this.board.cells.map((p, i): CellView | null => {
      if (!p) return null;
      if (p.team === team) return { id: p.id, team, type: p.type };
      if (this.publicIds.size === 0) {
        // The provisional layout is private, even if someone quits during setup.
        if (!this.ready[p.team] && !this.occupied[p.team].has(i)) return null;
        return { id: -1 - i, team: p.team };
      }
      const id = this.publicIds.get(p.id)!;
      return reveal ? { id, team: p.team, type: p.type } : { id, team: p.team };
    });
    return {
      phase: this.phase, team, turn: this.turn, ply: this.ply,
      ready: { self: this.ready[team], opponent: this.ready[other(team)] },
      board, winner: this.winner, reason: this.reason,
    };
  }

  /** Exército de `team` na ordem de posicionamento (para persistir). */
  setupOf(team: Team): { id: number; type: number }[] {
    return this.board.layoutOf(team).map((p) => ({ id: p.id, type: p.type }));
  }

  /**
   * Reconstrói uma partida em andamento a partir dos posicionamentos e jogadas gravados.
   */
  static restore(
    setups: Record<Team, { id: number; type: number }[]>,
    moves: Pick<MoveRecord, 'team' | 'from' | 'to'>[],
    scoutLongAttack = true,
  ): Match {
    const m = new Match(scoutLongAttack);
    for (const team of ['blue', 'red'] as Team[]) {
      const layout: Piece[] = setups[team].map((p) => ({ id: p.id, team, type: p.type }));
      m.board.place(team, layout);
      m.ready[team] = true;
    }
    m.indexStartingSquares();
    m.phase = 'playing';
    for (const mv of moves) m.move(mv.team, mv.from, mv.to);
    return m;
  }
}

