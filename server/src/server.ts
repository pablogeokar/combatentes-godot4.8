import { buildApp } from './app.js';
import { config } from './config.js';
import { createDb } from './db/index.js';
import { runMigrations } from './db/migrate.js';
import { createRepo } from './db/repo.js';
import { GameManager } from './game/manager.js';

const { db, pool } = createDb();
await runMigrations(db);
const repo = createRepo(db);

const manager = new GameManager({
  repo,
  scoutLongAttack: config.SCOUT_LONG_ATTACK,
  reconnectTimeoutMs: config.RECONNECT_TIMEOUT_S * 1000,
  log: console,
});
await manager.recover();

const app = await buildApp({ repo, manager, jwtSecret: config.JWT_SECRET, logger: true });
await app.listen({ port: config.PORT, host: config.HOST });

for (const signal of ['SIGINT', 'SIGTERM'] as const) {
  process.on(signal, async () => {
    await manager.flush();
    await app.close();
    await pool.end();
    process.exit(0);
  });
}
