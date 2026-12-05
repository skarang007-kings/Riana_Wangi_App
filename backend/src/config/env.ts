import dotenv from 'dotenv';

dotenv.config();

export const env = {
  nodeEnv: process.env.NODE_ENV ?? 'development',
  port: Number(process.env.PORT ?? 4000),
  corsOrigin: process.env.CORS_ORIGIN ?? '*',
  databaseUrl:
    process.env.DATABASE_URL ??
    'postgresql://riana_user:riana_dev_password_change_me@localhost:5432/riana_wangi',
  jwtAccessSecret:
    process.env.JWT_ACCESS_SECRET ?? 'dev-only-access-secret-change-in-prod-32c',
  jwtRefreshSecret:
    process.env.JWT_REFRESH_SECRET ?? 'dev-only-refresh-secret-change-in-prod-32c',
  jwtAccessExpiresIn: process.env.JWT_ACCESS_EXPIRES_IN ?? '15m',
  jwtRefreshExpiresIn: process.env.JWT_REFRESH_EXPIRES_IN ?? '7d',

  // Payment Gateway (QRIS)
  qrisProvider: process.env.QRIS_GATEWAY_PROVIDER ?? 'mock',
  qrisBaseUrl: process.env.QRIS_GATEWAY_BASE_URL ?? '',
  qrisServerKey: process.env.QRIS_GATEWAY_SERVER_KEY ?? '',
  qrisWebhookSecret:
    process.env.QRIS_WEBHOOK_SECRET ?? 'dev-only-qris-webhook-secret',

  // Delivery Providers
  gosendBaseUrl: process.env.GOSEND_API_BASE_URL ?? '',
  gosendClientId: process.env.GOSEND_CLIENT_ID ?? '',
  gosendPassKey: process.env.GOSEND_PASS_KEY ?? '',
  gosendWebhookSecret:
    process.env.GOSEND_WEBHOOK_SECRET ?? 'dev-only-gosend-webhook-secret',

  grabBaseUrl: process.env.GRABEXPRESS_API_BASE_URL ?? '',
  grabClientId: process.env.GRABEXPRESS_CLIENT_ID ?? '',
  grabClientSecret: process.env.GRABEXPRESS_CLIENT_SECRET ?? '',
  grabWebhookSecret:
    process.env.GRABEXPRESS_WEBHOOK_SECRET ?? 'dev-only-grab-webhook-secret',
};
