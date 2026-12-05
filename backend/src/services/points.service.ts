import crypto from 'node:crypto';
import type { Queryable } from '../db/database.js';
import { AppError } from '../utils/errors.js';
import { getPointRules } from './settings.service.js';

export async function applyPointTransaction(
  tx: Queryable,
  params: {
    userId: string;
    orderId?: string | null;
    type: 'EARN' | 'REDEEM' | 'REFUND' | 'ADJUST' | 'EXPIRE';
    delta: number;
    description: string;
    idempotencyKey: string;
  },
): Promise<{ applied: boolean; balanceAfter: number }> {
  // Idempotency guard prevents duplicate point ledger mutations
  const existing = await tx.query<{ balance_after: number }>(
    'SELECT balance_after FROM point_transactions WHERE idempotency_key = $1',
    [params.idempotencyKey],
  );
  if (existing.rows.length > 0) {
    return { applied: false, balanceAfter: existing.rows[0].balance_after };
  }

  const walletRes = await tx.query<{
    id: string;
    balance: number;
    total_earned: number;
    total_redeemed: number;
  }>('SELECT id, balance, total_earned, total_redeemed FROM loyalty_points WHERE user_id = $1', [
    params.userId,
  ]);

  if (walletRes.rows.length === 0) {
    throw new AppError(404, 'POINT_WALLET_NOT_FOUND', 'Loyalty point wallet not found');
  }

  const wallet = walletRes.rows[0];
  const nextBalance = wallet.balance + params.delta;
  if (nextBalance < 0) {
    throw new AppError(400, 'INSUFFICIENT_POINTS', 'Insufficient loyalty points balance');
  }

  const nextEarned =
    params.type === 'EARN' ? wallet.total_earned + Math.max(0, params.delta) : wallet.total_earned;
  const nextRedeemed =
    params.type === 'REDEEM'
      ? wallet.total_redeemed + Math.abs(params.delta)
      : params.type === 'REFUND'
        ? Math.max(0, wallet.total_redeemed - Math.max(0, params.delta))
        : wallet.total_redeemed;

  await tx.query(
    `UPDATE loyalty_points
     SET balance = $1, total_earned = $2, total_redeemed = $3, updated_at = CURRENT_TIMESTAMP
     WHERE user_id = $4`,
    [nextBalance, nextEarned, nextRedeemed, params.userId],
  );

  let expiresAt: string | null = null;
  if (params.type === 'EARN' && params.delta > 0) {
    const rules = await getPointRules(tx);
    const exp = new Date(Date.now() + rules.pointExpiryDays * 86400_000);
    expiresAt = exp.toISOString();
  }

  await tx.query(
    `INSERT INTO point_transactions (
      id, user_id, order_id, type, amount, balance_after, description, idempotency_key, expires_at
    ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
    [
      crypto.randomUUID(),
      params.userId,
      params.orderId ?? null,
      params.type,
      params.delta,
      nextBalance,
      params.description,
      params.idempotencyKey,
      expiresAt,
    ],
  );

  return { applied: true, balanceAfter: nextBalance };
}

export async function recordOrderCompletionMembershipProgress(
  tx: Queryable,
  params: {
    userId: string;
    orderTotalAmount: number;
    earnedPoints: number;
  },
): Promise<{ upgradedToTier: string | null }> {
  const memRes = await tx.query<{
    id: string;
    tier_id: string;
    lifetime_points: number;
    lifetime_spend: number;
  }>('SELECT id, tier_id, lifetime_points, lifetime_spend FROM memberships WHERE user_id = $1', [
    params.userId,
  ]);

  if (memRes.rows.length === 0) return { upgradedToTier: null };
  const mem = memRes.rows[0];
  const nextPoints = mem.lifetime_points + params.earnedPoints;
  const nextSpend = mem.lifetime_spend + params.orderTotalAmount;

  const tiersRes = await tx.query<{
    id: string;
    code: string;
    min_lifetime_points: number;
    min_lifetime_spend: number;
    sort_order: number;
  }>(
    `SELECT id, code, min_lifetime_points, min_lifetime_spend, sort_order
     FROM membership_tiers
     WHERE is_active = TRUE
     ORDER BY sort_order DESC`,
  );

  let nextTier = tiersRes.rows.find(
    (t) => nextPoints >= t.min_lifetime_points || nextSpend >= t.min_lifetime_spend,
  );
  if (!nextTier && tiersRes.rows.length > 0) {
    nextTier = tiersRes.rows[tiersRes.rows.length - 1];
  }

  const upgraded = nextTier && nextTier.id !== mem.tier_id ? nextTier.code : null;
  const upgradedAtValue = upgraded ? new Date().toISOString() : null;
  await tx.query(
    `UPDATE memberships
     SET lifetime_points = $1,
         lifetime_spend = $2,
         tier_id = $3,
         upgraded_at = COALESCE($4, upgraded_at),
         updated_at = CURRENT_TIMESTAMP
     WHERE id = $5`,
    [nextPoints, nextSpend, nextTier?.id ?? mem.tier_id, upgradedAtValue, mem.id],
  );

  return { upgradedToTier: upgraded };
}
