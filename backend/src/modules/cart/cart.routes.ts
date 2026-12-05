import crypto from 'node:crypto';
import { Router } from 'express';
import { z } from 'zod';
import type { Database, Queryable } from '../../db/database.js';
import { authenticate } from '../../middleware/auth.js';
import { validateBody } from '../../middleware/validate.js';
import {
  calculateServerPricing,
  evaluateVoucher,
  type PricedLineItem,
} from '../../services/pricing.service.js';
import { AppError, asyncHandler } from '../../utils/errors.js';

const addItemSchema = z.object({
  productId: z.string().min(1),
  variantId: z.string().min(1),
  quantity: z.number().int().min(1).max(99).default(1),
});

const updateItemSchema = z.object({
  quantity: z.number().int().min(0).max(99).optional(),
  isSelected: z.boolean().optional(),
});

const updateCartMetaSchema = z.object({
  voucherCode: z.string().trim().max(40).nullable().optional(),
  useRewardPoints: z.boolean().optional(),
  courierCode: z.enum(['gosend', 'grabexpress']).optional(),
});

const validateVoucherSchema = z.object({
  code: z.string().trim().min(1).max(40),
});

async function ensureCart(db: Queryable, userId: string) {
  const res = await db.query<{
    id: string;
    voucher_code: string | null;
    use_reward_points: boolean;
  }>('SELECT id, voucher_code, use_reward_points FROM carts WHERE user_id = $1', [
    userId,
  ]);
  if (res.rows.length > 0) return res.rows[0];

  const id = crypto.randomUUID();
  await db.query('INSERT INTO carts (id, user_id) VALUES ($1, $2)', [id, userId]);
  return { id, voucher_code: null, use_reward_points: false };
}

export async function loadCartResponse(
  db: Queryable,
  userId: string,
  courierCode: 'gosend' | 'grabexpress' = 'gosend',
) {
  const cart = await ensureCart(db, userId);

  const itemsRes = await db.query<{
    cart_item_id: string;
    product_id: string;
    variant_id: string;
    quantity: number;
    is_selected: boolean;
    name_id: string;
    name_en: string;
    reward_points: number;
    variant_label: string;
    unit_price: number;
    stock: number;
  }>(
    `SELECT ci.id AS cart_item_id, ci.product_id, ci.variant_id, ci.quantity, ci.is_selected,
            p.name_id, p.name_en, p.reward_points,
            pv.label AS variant_label, pv.price AS unit_price, pv.stock
     FROM cart_items ci
     JOIN products p ON p.id = ci.product_id
     JOIN product_variants pv ON pv.id = ci.variant_id
     WHERE ci.cart_id = $1 AND p.is_active = TRUE AND pv.is_active = TRUE
     ORDER BY ci.created_at ASC`,
    [cart.id],
  );

  const selectedItems: PricedLineItem[] = itemsRes.rows
    .filter((r) => r.is_selected)
    .map((r) => ({
      cartItemId: r.cart_item_id,
      productId: r.product_id,
      variantId: r.variant_id,
      productNameId: r.name_id,
      productNameEn: r.name_en,
      variantLabel: r.variant_label,
      unitPrice: r.unit_price,
      quantity: r.quantity,
      lineTotal: r.unit_price * r.quantity,
      rewardPointsEach: r.reward_points,
      availableStock: r.stock,
    }));

  const summary = await calculateServerPricing(db, {
    userId,
    items: selectedItems,
    voucherCode: cart.voucher_code,
    useRewardPoints: cart.use_reward_points,
    courierCode,
  });

  return {
    cartId: cart.id,
    voucherCode: summary.voucherCode,
    useRewardPoints: cart.use_reward_points,
    courierCode,
    items: itemsRes.rows.map((r) => ({
      id: r.cart_item_id,
      productId: r.product_id,
      variantId: r.variant_id,
      nameId: r.name_id,
      nameEn: r.name_en,
      variantLabel: r.variant_label,
      unitPrice: r.unit_price,
      quantity: r.quantity,
      isSelected: r.is_selected,
      availableStock: r.stock,
      lineTotal: r.unit_price * r.quantity,
    })),
    summary: {
      subtotal: summary.subtotal,
      memberDiscount: summary.memberDiscount,
      voucherDiscount: summary.voucherDiscount,
      pointsRedeemed: summary.pointsRedeemed,
      pointsDiscount: summary.pointsDiscount,
      shippingCost: summary.shippingCost,
      totalAmount: summary.totalAmount,
      estimatedPointsEarned: summary.estimatedPointsEarned,
      tierCode: summary.tierCode,
    },
  };
}

export function createCartRouter(db: Database): Router {
  const router = Router();
  router.use(authenticate);

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const courier =
        req.query.courierCode === 'grabexpress' ? 'grabexpress' : 'gosend';
      const data = await loadCartResponse(db, req.auth!.sub, courier);
      res.json(data);
    }),
  );

  router.post(
    '/items',
    validateBody(addItemSchema),
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const { productId, variantId, quantity } = req.body as z.infer<
        typeof addItemSchema
      >;

      const variantRes = await db.query<{ id: string; stock: number }>(
        `SELECT pv.id, pv.stock
         FROM product_variants pv
         JOIN products p ON p.id = pv.product_id
         WHERE pv.id = $1 AND pv.product_id = $2 AND pv.is_active = TRUE AND p.is_active = TRUE`,
        [variantId, productId],
      );
      if (variantRes.rows.length === 0) {
        throw new AppError(404, 'VARIANT_NOT_FOUND', 'Product variant not found');
      }

      const cart = await ensureCart(db, userId);
      const existing = await db.query<{ id: string; quantity: number }>(
        'SELECT id, quantity FROM cart_items WHERE cart_id = $1 AND variant_id = $2',
        [cart.id, variantId],
      );

      const newQty = (existing.rows[0]?.quantity ?? 0) + quantity;
      if (newQty > variantRes.rows[0].stock) {
        throw new AppError(
          400,
          'INSUFFICIENT_STOCK',
          `Requested quantity exceeds available stock (${variantRes.rows[0].stock})`,
        );
      }

      if (existing.rows.length > 0) {
        await db.query(
          `UPDATE cart_items SET quantity = $1, is_selected = TRUE, updated_at = CURRENT_TIMESTAMP
           WHERE id = $2`,
          [newQty, existing.rows[0].id],
        );
      } else {
        await db.query(
          `INSERT INTO cart_items (id, cart_id, product_id, variant_id, quantity, is_selected)
           VALUES ($1, $2, $3, $4, $5, TRUE)`,
          [crypto.randomUUID(), cart.id, productId, variantId, quantity],
        );
      }

      res.status(201).json(await loadCartResponse(db, userId));
    }),
  );

  router.patch(
    '/items/:itemId',
    validateBody(updateItemSchema),
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const body = req.body as z.infer<typeof updateItemSchema>;
      const cart = await ensureCart(db, userId);

      const itemRes = await db.query<{
        id: string;
        variant_id: string;
        stock: number;
      }>(
        `SELECT ci.id, ci.variant_id, pv.stock
         FROM cart_items ci
         JOIN product_variants pv ON pv.id = ci.variant_id
         WHERE ci.id = $1 AND ci.cart_id = $2`,
        [req.params.itemId, cart.id],
      );

      if (itemRes.rows.length === 0) {
        throw new AppError(404, 'CART_ITEM_NOT_FOUND', 'Cart item not found');
      }

      if (body.quantity === 0) {
        await db.query('DELETE FROM cart_items WHERE id = $1', [req.params.itemId]);
      } else {
        if (body.quantity !== undefined && body.quantity > itemRes.rows[0].stock) {
          throw new AppError(
            400,
            'INSUFFICIENT_STOCK',
            `Requested quantity exceeds available stock (${itemRes.rows[0].stock})`,
          );
        }
        await db.query(
          `UPDATE cart_items
           SET quantity = COALESCE($1, quantity),
               is_selected = COALESCE($2, is_selected),
               updated_at = CURRENT_TIMESTAMP
           WHERE id = $3`,
          [body.quantity ?? null, body.isSelected ?? null, req.params.itemId],
        );
      }

      res.json(await loadCartResponse(db, userId));
    }),
  );

  router.delete(
    '/items/:itemId',
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const cart = await ensureCart(db, userId);
      await db.query('DELETE FROM cart_items WHERE id = $1 AND cart_id = $2', [
        req.params.itemId,
        cart.id,
      ]);
      res.json(await loadCartResponse(db, userId));
    }),
  );

  router.patch(
    '/',
    validateBody(updateCartMetaSchema),
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const body = req.body as z.infer<typeof updateCartMetaSchema>;
      const cart = await ensureCart(db, userId);

      let nextVoucher = cart.voucher_code;
      if (body.voucherCode !== undefined) {
        if (body.voucherCode === null || body.voucherCode === '') {
          nextVoucher = null;
        } else {
          const snapshot = await loadCartResponse(db, userId);
          const tierRes = await db.query<{ sort_order: number }>(
            `SELECT mt.sort_order FROM memberships m JOIN membership_tiers mt ON mt.id = m.tier_id WHERE m.user_id = $1`,
            [userId],
          );
          const evaluated = await evaluateVoucher(
            db,
            body.voucherCode,
            snapshot.summary.subtotal,
            tierRes.rows[0]?.sort_order ?? 1,
          );
          nextVoucher = evaluated.code;
        }
      }

      await db.query(
        `UPDATE carts
         SET voucher_code = $1,
             use_reward_points = COALESCE($2, use_reward_points),
             updated_at = CURRENT_TIMESTAMP
         WHERE id = $3`,
        [nextVoucher, body.useRewardPoints ?? null, cart.id],
      );

      res.json(await loadCartResponse(db, userId, body.courierCode ?? 'gosend'));
    }),
  );

  router.post(
    '/validate-voucher',
    validateBody(validateVoucherSchema),
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const { code } = req.body as z.infer<typeof validateVoucherSchema>;
      const snapshot = await loadCartResponse(db, userId);
      const tierRes = await db.query<{ sort_order: number }>(
        `SELECT mt.sort_order FROM memberships m JOIN membership_tiers mt ON mt.id = m.tier_id WHERE m.user_id = $1`,
        [userId],
      );
      const evaluated = await evaluateVoucher(
        db,
        code,
        snapshot.summary.subtotal,
        tierRes.rows[0]?.sort_order ?? 1,
      );
      res.json(evaluated);
    }),
  );

  return router;
}
