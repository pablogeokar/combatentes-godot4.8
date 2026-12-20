export type Team = 'blue' | 'red';
export type Winner = Team | 'draw';

export const PIECE = {
  SPY: 1, SCOUT: 2, MINER: 3, SERGEANT: 4, LIEUTENANT: 5, CAPTAIN: 6,
  MAJOR: 7, COLONEL: 8, GENERAL: 9, MARSHAL: 10, BOMB: 11, FLAG: 12,
} as const;

/** Quantidade de fichas por tipo (índice = tipo). Total: 40. */
export const COUNTS = [0, 1, 8, 5, 4, 4, 4, 3, 2, 1, 1, 6, 1] as const;

export const PIECE_NAMES = [
  '', 'Espião', 'Soldado', 'Cabo Armeiro', 'Sargento', 'Tenente', 'Capitão',
  'Major', 'Coronel', 'General', 'Marechal', 'Bomba', 'Bandeira',
] as const;

export interface Piece {
  id: number;
  team: Team;
  type: number; // 1..12
}

export interface Pos {
  x: number;
  y: number;
}

export interface CombatResult {
  /** Peça vencedora (null em empate). */
  winner: Piece | null;
  loser: Piece | null;
  tie: boolean;
  flagCaptured: boolean;
  bombDisarmed: boolean;
  message: string;
}

export const other = (t: Team): Team => (t === 'blue' ? 'red' : 'blue');
export const rankOf = (type: number): number => (type === PIECE.BOMB ? -1 : type === PIECE.FLAG ? 0 : type);
