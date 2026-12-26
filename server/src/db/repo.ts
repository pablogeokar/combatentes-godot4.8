import { and, asc, desc, eq, inArray, or } from 'drizzle-orm';
import type { Db } from './index.js';
import { formations, matches, moves, users, type SetupPiece } from './schema.js';
import type { EndReason, MoveRecord } from '../game/match.js';
import type { Team, Winner } from '../game/types.js';

export function createRepo(db: Db) {
  return {
    async createUser(username: string, passwordHash: string) {
      const [row] = await db.insert(users).values({ username, passwordHash }).onConflictDoNothing().returning();
      return row ?? null;
    },
    async findUserByName(username: string) {
      const [row] = await db.select().from(users).where(eq(users.username, username));
      return row ?? null;
    },
    async findUserById(id: string) {
      const [row] = await db.select().from(users).where(eq(users.id, id));
      return row ?? null;
    },
    async listFormations(userId: string) {
      return db.select({ name: formations.name, cells: formations.cells }).from(formations)
        .where(eq(formations.userId, userId)).orderBy(asc(formations.name));
    },
    async saveFormation(userId: string, name: string, cells: number[], replace: boolean) {
      const insert = db.insert(formations).values({ userId, name, cells });
      const rows = await (replace
        ? insert.onConflictDoUpdate({ target: [formations.userId, formations.name], set: { cells } })
        : insert.onConflictDoNothing()).returning({ name: formations.name });
      return rows.length === 1;
    },
    async editFormation(userId: string, name: string, cells: number[], newName?: string) {
      // Match the version the player saw before confirming on another device.
      const current = and(eq(formations.userId, userId), eq(formations.name, name), eq(formations.cells, cells));
      const change = newName === undefined
        ? db.delete(formations).where(current)
        : db.update(formations).set({ name: newName }).where(current);
      try {
        const rows = await change.returning();
        return rows.length ? 'ok' : 'stale';
      } catch (error) {
        const cause = error instanceof Error ? error.cause : undefined;
        if (cause && typeof cause === 'object' && 'code' in cause && cause.code === '23505') return 'duplicate';
        throw error;
      }
    },
    async createMatch(blueUserId: string, redUserId: string, roomCode: string | null) {
      const [row] = await db.insert(matches).values({ blueUserId, redUserId, roomCode, status: 'setup' }).returning({ id: matches.id });
      return row!.id;
    },
    async startMatch(id: string, blueSetup: SetupPiece[], redSetup: SetupPiece[]) {
      await db.update(matches).set({ status: 'playing', blueSetup, redSetup, startedAt: new Date() }).where(eq(matches.id, id));
    },
    async insertMove(matchId: string, m: MoveRecord) {
      await db.insert(moves).values({
        matchId, ply: m.ply, team: m.team,
        fromX: m.from.x, fromY: m.from.y, toX: m.to.x, toY: m.to.y,
        attackerType: m.attackerType, defenderType: m.defenderType, outcome: m.outcome,
      });
    },
    async finishMatch(id: string, winner: Winner, reason: EndReason) {
      await db.update(matches).set({ status: 'finished', winner, endReason: reason, finishedAt: new Date() }).where(eq(matches.id, id));
    },
    /** Partidas que não podem ser retomadas após reinício (ainda em posicionamento). */
    async abandonSetupMatches() {
      await db.update(matches).set({ status: 'abandoned', finishedAt: new Date() }).where(eq(matches.status, 'setup'));
    },
    async loadPlayingMatches() {
      const rows = await db.select().from(matches).where(eq(matches.status, 'playing'));
      const out = [];
      for (const m of rows) {
        const list = await db.select().from(moves).where(eq(moves.matchId, m.id)).orderBy(asc(moves.ply));
        out.push({ match: m, moves: list });
      }
      return out;
    },
    async listMatchesForUser(userId: string, limit = 20) {
      return db.select({
        id: matches.id, status: matches.status, winner: matches.winner, endReason: matches.endReason,
        blueUserId: matches.blueUserId, redUserId: matches.redUserId,
        createdAt: matches.createdAt, finishedAt: matches.finishedAt,
      }).from(matches)
        .where(and(or(eq(matches.blueUserId, userId), eq(matches.redUserId, userId)), inArray(matches.status, ['playing', 'finished'])))
        .orderBy(desc(matches.createdAt)).limit(limit);
    },
    async getMatch(id: string) {
      const [m] = await db.select().from(matches).where(eq(matches.id, id));
      if (!m) return null;
      const list = await db.select().from(moves).where(eq(moves.matchId, id)).orderBy(asc(moves.ply));
      return { match: m, moves: list };
    },
  };
}

export type Repo = ReturnType<typeof createRepo>;
export type { Team };
