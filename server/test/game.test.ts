import { describe, expect, it } from 'vitest';
import { Board } from '../src/game/board.js';
import { GameError, Match } from '../src/game/match.js';
import { PIECE, type Piece } from '../src/game/types.js';

const p = (id: number, team: 'blue' | 'red', type: number): Piece => ({ id, team, type });

describe('Board', () => {
  it('lagos e limites bloqueiam movimento', () => {
    const b = new Board();
    b.set({ x: 1, y: 4 }, p(1, 'blue', PIECE.SERGEANT));
    const moves = b.validMoves({ x: 1, y: 4 });
    expect(moves).not.toContainEqual({ x: 2, y: 4 });
    expect(moves).toContainEqual({ x: 0, y: 4 });
  });

  it('soldado anda em linha e ataca de longe; sem a flag só ataca vizinho', () => {
    const b = new Board(true);
    b.set({ x: 0, y: 0 }, p(1, 'blue', PIECE.SCOUT));
    b.set({ x: 0, y: 3 }, p(2, 'red', PIECE.MAJOR));
    expect(b.validMoves({ x: 0, y: 0 })).toContainEqual({ x: 0, y: 3 });
    b.scoutLongAttack = false;
    expect(b.validMoves({ x: 0, y: 0 })).not.toContainEqual({ x: 0, y: 3 });
  });

  it('regras de combate', () => {
    const b = new Board();
    const r = (a: number, d: number) => b.resolveCombat(p(1, 'blue', a), p(2, 'red', d));
    expect(r(PIECE.SPY, PIECE.MARSHAL).winner?.type).toBe(PIECE.SPY);
    expect(r(PIECE.MARSHAL, PIECE.SPY).winner?.type).toBe(PIECE.MARSHAL);
    expect(r(PIECE.MINER, PIECE.BOMB).bombDisarmed).toBe(true);
    expect(r(PIECE.MARSHAL, PIECE.BOMB).winner?.type).toBe(PIECE.BOMB);
    expect(r(PIECE.MAJOR, PIECE.MAJOR).tie).toBe(true);
    expect(r(PIECE.SPY, PIECE.FLAG).flagCaptured).toBe(true);
  });
});

describe('Match', () => {
  const ready = () => {
    const m = new Match();
    m.setReady('blue');
    m.setReady('red');
    return m;
  };

  it('cada exército tem 40 fichas e a partida começa quando ambos confirmam', () => {
    const m = new Match();
    expect(m.board.layoutOf('blue')).toHaveLength(40);
    expect(m.board.layoutOf('red')).toHaveLength(40);
    expect(m.setReady('blue')).toBe(false);
    expect(m.setReady('red')).toBe(true);
    expect(m.phase).toBe('playing');
    expect(m.turn).toBe('blue');
  });

  it('não deixa trocar fichas do adversário nem fora da fase de setup', () => {
    const m = new Match();
    expect(() => m.swap('blue', { x: 0, y: 6 }, { x: 0, y: 0 })).toThrow(GameError);
    m.swap('blue', { x: 0, y: 6 }, { x: 1, y: 6 });
    m.setReady('blue');
    expect(() => m.shuffle('blue')).toThrow(GameError);
  });

  it('a visão não revela patentes do adversário', () => {
    const m = ready();
    const view = m.viewFor('blue');
    for (const c of view.board) if (c?.team === 'red') expect(c.type).toBeUndefined();
    for (const c of view.board) if (c?.team === 'blue') expect(c.type).toBeDefined();
  });

  it('oculta IDs privados e trocas mesmo ao sincronizar uma formação parcial', () => {
    const m = new Match();
    m.updateProgress('red', [0, 1]);
    const before = m.viewFor('blue');
    m.swap('red', { x: 0, y: 0 }, { x: 1, y: 0 });
    expect(m.viewFor('blue')).toEqual(before);
    expect(() => m.updateProgress('red', [1, 1])).toThrow(GameError);
    m.setReady('red');
    expect(() => m.updateProgress('red', [])).toThrow(GameError);
    const full = m.viewFor('blue').board.slice(0, 40);
    expect(full.filter(Boolean)).toHaveLength(40);
    m.setReady('blue');
    expect(m.viewFor('blue').board.slice(0, 40)).toEqual(full);
  });

  it('valida turno e movimento', () => {
    const m = ready();
    expect(() => m.move('red', { x: 0, y: 3 }, { x: 0, y: 4 })).toThrow(/turno/);
    expect(() => m.move('blue', { x: 0, y: 9 }, { x: 5, y: 5 })).toThrow(GameError);
  });

  it('turno alterna e restore reproduz o mesmo estado', () => {
    const m = ready();
    const setups = { blue: m.setupOf('blue'), red: m.setupOf('red') };
    const from = m.board.pieces().find(({ pos, piece }) => piece.team === 'blue' && m.board.validMoves(pos).length)!;
    const to = m.board.validMoves(from.pos)[0]!;
    m.move('blue', from.pos, to);
    expect(m.turn).toBe('red');
    const copy = Match.restore(setups, m.moves, true);
    expect(copy.turn).toBe('red');
    expect(copy.ply).toBe(1);
    expect(copy.viewFor('blue')).toEqual(m.viewFor('blue'));
  });

  it('desistência e abandono encerram com o outro como vencedor', () => {
    const m = ready();
    m.resign('blue');
    expect(m.winner).toBe('red');
    expect(m.reason).toBe('resign');
    const n = ready();
    n.abandon('red');
    expect(n.winner).toBe('blue');
  });

  it('captura de bandeira encerra a partida', () => {
    const m = ready();
    for (const { pos } of m.board.pieces()) m.board.set(pos, null);
    m.board.set({ x: 0, y: 5 }, p(1, 'blue', PIECE.SPY));
    m.board.set({ x: 0, y: 4 }, p(40, 'red', PIECE.FLAG));
    m.board.set({ x: 9, y: 9 }, p(2, 'blue', PIECE.FLAG));
    m.board.set({ x: 9, y: 0 }, p(41, 'red', PIECE.SPY));
    m.move('blue', { x: 0, y: 5 }, { x: 0, y: 4 });
    expect(m.winner).toBe('blue');
    expect(m.reason).toBe('flag');
  });
});
