import { Database } from './database.js';
import { seedDatabase } from './seedData.js';

async function main(): Promise<void> {
  const db = new Database();
  try {
    await db.runMigrations();
    await db.withTransaction(async (tx) => {
      await seedDatabase(tx);
    });
    console.log('PostgreSQL seed data applied.');
  } finally {
    await db.close();
  }
}

main().catch((err) => {
  console.error('Seeding failed:', err);
  process.exit(1);
});
