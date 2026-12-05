import cors from 'cors';
import express, { type Express, type Request } from 'express';
import fs from 'node:fs';
import helmet from 'helmet';
import { env } from './config/env.js';
import type { Database } from './db/database.js';
import { createAddressesRouter } from './modules/addresses/addresses.routes.js';
import { createAdminRouter } from './modules/admin/admin.routes.js';
import { createAuthRouter } from './modules/auth/auth.routes.js';
import { createCartRouter } from './modules/cart/cart.routes.js';
import { createCatalogRouter } from './modules/catalog/catalog.routes.js';
import { createDeliveriesRouter } from './modules/deliveries/deliveries.routes.js';
import { createMembershipRouter } from './modules/membership/membership.routes.js';
import { createOrdersRouter } from './modules/orders/orders.routes.js';
import { createPaymentsRouter } from './modules/payments/payments.routes.js';
import { createReviewsRouter, getUploadsDir } from './modules/reviews/reviews.routes.js';
import { errorHandler } from './utils/errors.js';

export function createApp(db: Database): Express {
  const app = express();

  app.use(
    helmet({
      crossOriginResourcePolicy: { policy: 'cross-origin' },
    }),
  );
  app.use(
    cors({
      origin: env.corsOrigin === '*' ? true : env.corsOrigin.split(','),
      credentials: true,
    }),
  );

  // Allow larger base64 photo/10s-video payload only for review media uploads
  app.use('/api/v1/reviews/media', express.json({ limit: '25mb' }));

  app.use(
    express.json({
      limit: '1mb',
      verify: (req, _res, buf) => {
        (req as Request & { rawBody?: string }).rawBody = buf.toString('utf8');
      },
    }),
  );

  const uploadsDir = getUploadsDir();
  fs.mkdirSync(uploadsDir, { recursive: true });
  app.use('/uploads', express.static(uploadsDir));

  app.get('/health', async (_req, res) => {
    await db.query('SELECT 1');
    res.json({
      status: 'ok',
      service: 'riana-wangi-backend',
      timestamp: new Date().toISOString(),
    });
  });

  app.use('/api/v1/auth', createAuthRouter(db));
  app.use('/api/v1', createCatalogRouter(db));
  app.use('/api/v1', createReviewsRouter(db));
  app.use('/api/v1/cart', createCartRouter(db));
  app.use('/api/v1/addresses', createAddressesRouter(db));
  app.use('/api/v1/orders', createOrdersRouter(db));
  app.use('/api/v1', createMembershipRouter(db));
  app.use('/api/v1/payments', createPaymentsRouter(db));
  app.use('/api/v1/deliveries', createDeliveriesRouter(db));
  app.use('/api/v1/admin', createAdminRouter(db));

  app.use(errorHandler);
  return app;
}
