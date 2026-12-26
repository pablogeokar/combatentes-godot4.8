import { index, integer, jsonb, pgEnum, pgTable, serial, smallint, text, timestamp, uniqueIndex, uuid } from 'drizzle-orm/pg-core';

export const matchStatus = pgEnum('match_status', ['setup', 'playing', 'finished', 'abandoned']);
export const winnerEnum = pgEnum('winner', ['blue', 'red', 'draw']);
export const endReason = pgEnum('end_reason', ['flag', 'no_moves', 'resign', 'abandon']);
export const teamEnum = pgEnum('team', ['blue', 'red']);
export const outcomeEnum = pgEnum('move_outcome', ['move', 'attacker_wins', 'defender_wins', 'tie']);

export const users = pgTable(
  'users',
  {
    id: uuid('id').primaryKey().defaultRandom(),
    username: text('username').notNull(),
    passwordHash: text('password_hash').notNull(),
    createdAt: timestamp('created_at', { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [uniqueIndex('users_username_idx').on(t.username)],
);

export type SetupPiece = { id: number; type: number };

export const matches = pgTable(
  'matches',
  {
    id: uuid('id').primaryKey().defaultRandom(),
    status: matchStatus('status').notNull().default('setup'),
    roomCode: text('room_code'),
    blueUserId: uuid('blue_user_id').references(() => users.id),
    redUserId: uuid('red_user_id').references(() => users.id),
    /** Posicionamento inicial de cada exército (gravado quando a partida começa). */
    blueSetup: jsonb('blue_setup').$type<SetupPiece[]>(),
    redSetup: jsonb('red_setup').$type<SetupPiece[]>(),
    winner: winnerEnum('winner'),
    endReason: endReason('end_reason'),
    createdAt: timestamp('created_at', { withTimezone: true }).notNull().defaultNow(),
    startedAt: timestamp('started_at', { withTimezone: true }),
    finishedAt: timestamp('finished_at', { withTimezone: true }),
  },
  (t) => [index('matches_status_idx').on(t.status), index('matches_blue_idx').on(t.blueUserId), index('matches_red_idx').on(t.redUserId)],
);

export const moves = pgTable(
  'moves',
  {
    id: serial('id').primaryKey(),
    matchId: uuid('match_id').notNull().references(() => matches.id, { onDelete: 'cascade' }),
    ply: integer('ply').notNull(),
    team: teamEnum('team').notNull(),
    fromX: smallint('from_x').notNull(),
    fromY: smallint('from_y').notNull(),
    toX: smallint('to_x').notNull(),
    toY: smallint('to_y').notNull(),
    attackerType: smallint('attacker_type').notNull(),
    defenderType: smallint('defender_type'),
    outcome: outcomeEnum('outcome').notNull(),
    createdAt: timestamp('created_at', { withTimezone: true }).notNull().defaultNow(),
  },
  (t) => [uniqueIndex('moves_match_ply_idx').on(t.matchId, t.ply)],
);

export const formations = pgTable(
  'formations',
  {
    userId: uuid('user_id').notNull().references(() => users.id, { onDelete: 'cascade' }),
    name: text('name').notNull(),
    cells: jsonb('cells').$type<number[]>().notNull(),
  },
  (t) => [uniqueIndex('formations_user_name_idx').on(t.userId, t.name)],
);
