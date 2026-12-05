import { Router } from 'express';
import type { Database } from '../../db/database.js';
import { authenticate } from '../../middleware/auth.js';
import { getPointRules } from '../../services/settings.service.js';
import { AppError, asyncHandler } from '../../utils/errors.js';

export function createMembershipRouter(db: Database): Router {
  const router = Router();

  router.get(
    '/membership',
    authenticate,
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const memRes = await db.query<{
        id: string;
        membership_code: string;
        tier_id: string;
        lifetime_points: number;
        lifetime_spend: number;
        status: string;
        code: string;
        name_id: string;
        name_en: string;
        discount_percent: number;
        point_multiplier: number;
        free_shipping: boolean;
        benefits_id: string;
        benefits_en: string;
        sort_order: number;
      }>(
        `SELECT m.*, mt.code, mt.name_id, mt.name_en, mt.discount_percent,
                mt.point_multiplier, mt.free_shipping, mt.benefits_id, mt.benefits_en, mt.sort_order
         FROM memberships m
         JOIN membership_tiers mt ON mt.id = m.tier_id
         WHERE m.user_id = $1`,
        [userId],
      );

      if (memRes.rows.length === 0) {
        throw new AppError(404, 'MEMBERSHIP_NOT_FOUND', 'Membership not found');
      }
      const current = memRes.rows[0];

      const allTiers = await db.query<{
        id: string;
        code: string;
        name_id: string;
        name_en: string;
        min_lifetime_points: number;
        min_lifetime_spend: number;
        discount_percent: number;
        point_multiplier: number;
        free_shipping: boolean;
        benefits_id: string;
        benefits_en: string;
        sort_order: number;
      }>(
        `SELECT id, code, name_id, name_en, min_lifetime_points, min_lifetime_spend,
                discount_percent, point_multiplier, free_shipping, benefits_id, benefits_en, sort_order
         FROM membership_tiers
         WHERE is_active = TRUE
         ORDER BY sort_order ASC`,
      );

      const nextTier = allTiers.rows.find(
        (t) => t.sort_order > current.sort_order,
      );

      res.json({
        membership: {
          id: current.id,
          membershipCode: current.membership_code,
          status: current.status,
          lifetimePoints: current.lifetime_points,
          lifetimeSpend: current.lifetime_spend,
          currentTier: {
            code: current.code,
            nameId: current.name_id,
            nameEn: current.name_en,
            discountPercent: current.discount_percent,
            pointMultiplier: current.point_multiplier,
            freeShipping: current.free_shipping,
            benefitsId: JSON.parse(current.benefits_id),
            benefitsEn: JSON.parse(current.benefits_en),
          },
          nextTier: nextTier
            ? {
                code: nextTier.code,
                nameId: nextTier.name_id,
                nameEn: nextTier.name_en,
                pointsRemaining: Math.max(
                  0,
                  nextTier.min_lifetime_points - current.lifetime_points,
                ),
                spendRemaining: Math.max(
                  0,
                  nextTier.min_lifetime_spend - current.lifetime_spend,
                ),
              }
            : null,
        },
        tiers: allTiers.rows.map((t) => ({
          ...t,
          benefitsId: JSON.parse(t.benefits_id),
          benefitsEn: JSON.parse(t.benefits_en),
        })),
      });
    }),
  );

  router.get(
    '/points',
    authenticate,
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const wallet = await db.query(
        'SELECT balance, total_earned, total_redeemed, updated_at FROM loyalty_points WHERE user_id = $1',
        [userId],
      );
      const ledger = await db.query(
        `SELECT id, order_id, type, amount, balance_after, description, expires_at, created_at
         FROM point_transactions
         WHERE user_id = $1
         ORDER BY created_at DESC
         LIMIT 50`,
        [userId],
      );
      const rules = await getPointRules(db);

      res.json({
        wallet: wallet.rows[0] ?? {
          balance: 0,
          total_earned: 0,
          total_redeemed: 0,
        },
        rules,
        transactions: ledger.rows,
      });
    }),
  );

  router.get(
    '/notifications',
    authenticate,
    asyncHandler(async (req, res) => {
      const rows = await db.query(
        'SELECT * FROM notifications WHERE user_id = $1 ORDER BY created_at DESC LIMIT 30',
        [req.auth!.sub],
      );
      res.json({ notifications: rows.rows });
    }),
  );

  router.patch(
    '/notifications/:id/read',
    authenticate,
    asyncHandler(async (req, res) => {
      await db.query(
        'UPDATE notifications SET is_read = TRUE WHERE id = $1 AND user_id = $2',
        [req.params.id, req.auth!.sub],
      );
      res.json({ updated: true });
    }),
  );

  return router;
}
