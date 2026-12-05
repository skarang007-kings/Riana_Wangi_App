import type { Queryable } from '../db/database.js';

export interface PointRules {
  idrPerPointEarned: number;
  pointRedeemValueIdr: number;
  maxRedeemPercentOfSubtotal: number;
  pointExpiryDays: number;
  allowPointRedemption: boolean;
}

export interface ShippingRules {
  freeShippingMinSubtotal: number;
  gosendBaseFee: number;
  grabExpressBaseFee: number;
}

export interface PaymentConfig {
  qrisExpiryMinutes: number;
}

const DEFAULT_POINT_RULES: PointRules = {
  idrPerPointEarned: 10000,
  pointRedeemValueIdr: 100,
  maxRedeemPercentOfSubtotal: 30,
  pointExpiryDays: 365,
  allowPointRedemption: true,
};

const DEFAULT_SHIPPING_RULES: ShippingRules = {
  freeShippingMinSubtotal: 250000,
  gosendBaseFee: 18000,
  grabExpressBaseFee: 20000,
};

const DEFAULT_PAYMENT_CONFIG: PaymentConfig = {
  qrisExpiryMinutes: 15,
};

async function getSetting<T>(
  db: Queryable,
  key: string,
  fallback: T,
): Promise<T> {
  const result = await db.query<{ value_json: string }>(
    'SELECT value_json FROM app_settings WHERE key = $1',
    [key],
  );
  if (result.rows.length === 0) return fallback;
  try {
    return { ...fallback, ...JSON.parse(result.rows[0].value_json) };
  } catch {
    return fallback;
  }
}

export async function getPointRules(db: Queryable): Promise<PointRules> {
  return getSetting(db, 'point_rules', DEFAULT_POINT_RULES);
}

export async function getShippingRules(db: Queryable): Promise<ShippingRules> {
  return getSetting(db, 'shipping_rules', DEFAULT_SHIPPING_RULES);
}

export async function getPaymentConfig(db: Queryable): Promise<PaymentConfig> {
  return getSetting(db, 'payment_config', DEFAULT_PAYMENT_CONFIG);
}
