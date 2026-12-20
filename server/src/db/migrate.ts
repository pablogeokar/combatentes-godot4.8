import { migrate } from 'drizzle-orm/node-postgres/migrator';
import { createDb, type Db } from './index.js';

export async function runMigrations(db: Db) {
  await migrate(db, { migrationsFolder: new URL('../../drizzle', import.meta.url).pathname });
}

// Execução direta: npm run db:migrate
if (process.argv[1] && import.meta.url === new URL(`file://${process.argv[1]}`).href) {
  const { db, pool } = createDb();
  runMigrations(db).then(() => pool.end()).then(() => console.log('Migrações aplicadas.'));
}
