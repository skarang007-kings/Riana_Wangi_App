import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { newDb } from 'pg-mem';
import { createApp } from '../src/app.js';
import { env } from '../src/config/env.js';
import { Database } from '../src/db/database.js';
import { seedDatabase } from '../src/db/seedData.js';

async function startDevMemoryServer(): Promise<void> {
  const mem = newDb({ autoCreateForeignKeyIndices: true });
  const { Pool } = mem.adapters.createPg();
  const pool = new Pool();

  const __dirname = path.dirname(fileURLToPath(import.meta.url));
  const schemaPath = path.resolve(__dirname, '../migrations/001_initial_schema.sql');
  const schemaSql = fs.readFileSync(schemaPath, 'utf8');
  await pool.query(schemaSql);

  const db = new Database(pool);
  await db.withTransaction(async (tx) => {
    await seedDatabase(tx);
  });

  const app = createApp(db);
  app.listen(env.port, () => {
    console.log(
      `[DEV IN-MEMORY DB] RIANA WANGI API listening on http://localhost:${env.port} (ephemeral data for local preview)`,
    );
  });
}

startDevMemoryServer().catch((err) => {
  console.error('Failed to start dev-memory server:', err);
  process.exit(1);
});
