import { createApp } from './app.js';
import { assertProductionEnv, env } from './config/env.js';
import { Database } from './db/database.js';
import { seedDatabase } from './db/seedData.js';

async function bootstrap(): Promise<void> {
  assertProductionEnv();

  const db = new Database();
  await db.runMigrations();
  if (env.nodeEnv !== 'production') {
    await db.withTransaction(async (tx) => {
      await seedDatabase(tx);
    });
  } else {
    const existingUsers = await db.query<{ cnt: string }>(
      'SELECT COUNT(*) AS cnt FROM users',
    );
    if (Number(existingUsers.rows[0]?.cnt ?? 0) === 0) {
      await db.withTransaction(async (tx) => {
        await seedDatabase(tx);
      });
      console.log('Initial seed data applied to empty production database.');
    }
  }

  const app = createApp(db);
  app.listen(env.port, '0.0.0.0', () => {
    console.log(`RIANA WANGI API listening on http://0.0.0.0:${env.port}`);
  });
}

bootstrap().catch((err) => {
  console.error('Failed to start server:', err);
  process.exit(1);
});
