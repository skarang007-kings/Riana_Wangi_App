import { Database } from './database.js';

async function main(): Promise<void> {
  const db = new Database();
  try {
    await db.runMigrations();
    console.log('PostgreSQL schema migration completed.');
  } finally {
    await db.close();
  }
}

main().catch((err) => {
  console.error('Migration failed:', err);
  process.exit(1);
});
