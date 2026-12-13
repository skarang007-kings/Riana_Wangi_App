import dotenv from 'dotenv';

dotenv.config();

export const env = {
  nodeEnv: process.env.NODE_ENV ?? 'development',
  port: Number(process.env.PORT ?? 4000),
  corsOrigin: process.env.CORS_ORIGIN ?? '*',
  databaseUrl:
    process.env.DATABASE_URL ??
    'postgresql://riana_user:riana_dev_password_change_me@localhost:5432/riana_wangi',
  databaseSsl: process.env.DATABASE_SSL === 'true',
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

export function assertProductionEnv(): void {
  if (env.nodeEnv !== 'production') {
    return;
  }

  const missingOrWeak: string[] = [];
  if (env.jwtAccessSecret.startsWith('dev-only-') || env.jwtAccessSecret.length < 32) {
    missingOrWeak.push('JWT_ACCESS_SECRET');
  }
  if (env.jwtRefreshSecret.startsWith('dev-only-') || env.jwtRefreshSecret.length < 32) {
    missingOrWeak.push('JWT_REFRESH_SECRET');
  }
  if (missingOrWeak.length > 0) {
    throw new Error(
      `Unsafe production environment variables: ${missingOrWeak.join(', ')}. Set strong secrets (32+ chars) before starting in production.`,
    );
  }
  if (env.corsOrigin === '*') {
    console.warn(
      'WARNING: CORS_ORIGIN is set to "*" in production. Restrict it to your Admin and Web app domains.',
    );
  }
}
