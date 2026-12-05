import crypto from 'node:crypto';
import { Router } from 'express';
import { z } from 'zod';
import type { Database } from '../../db/database.js';
import { authenticate } from '../../middleware/auth.js';
import { validateBody } from '../../middleware/validate.js';
import { applyPointTransaction } from '../../services/points.service.js';
import {
  calculateServerPricing,
  type PricedLineItem,
} from '../../services/pricing.service.js';
import { recordAuditLog } from '../../utils/audit.js';
import { AppError, asyncHandler } from '../../utils/errors.js';

const createOrderSchema = z.object({
  addressId: z.string().min(1),
  courierCode: z.enum(['gosend', 'grabexpress']).default('gosend'),
  voucherCode: z.string().trim().max(40).nullable().optional(),
  useRewardPoints: z.boolean().default(false),
  idempotencyKey: z.string().trim().min(8).max(120).optional(),
});

export function createOrdersRouter(db: Database): Router {
  const router = Router();
  router.use(authenticate);

  router.post(
    '/',
    validateBody(createOrderSchema),
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const body = req.body as z.infer<typeof createOrderSchema>;
      const headerIdem = req.header('Idempotency-Key')?.trim();
      const idempotencyKey = headerIdem || body.idempotencyKey;

      if (!idempotencyKey) {
        throw new AppError(
          400,
          'IDEMPOTENCY_KEY_REQUIRED',
          'Idempotency-Key header or body.idempotencyKey is required to prevent duplicate orders',
        );
      }

      // Duplicate order protection
      const existingOrder = await db.query<{ id: string }>(
        'SELECT id FROM orders WHERE idempotency_key = $1 AND user_id = $2',
        [idempotencyKey, userId],
      );
      if (existingOrder.rows.length > 0) {
        const loaded = await loadOrderDetail(db, existingOrder.rows[0].id, userId);
        res.status(200).json({ deduplicated: true, order: loaded });
        return;
      }

      const orderId = crypto.randomUUID();

      await db.withTransaction(async (tx) => {
        // 1. Validate shipping address belongs to user
        const addrRes = await tx.query(
          'SELECT * FROM user_addresses WHERE id = $1 AND user_id = $2',
          [body.addressId, userId],
        );
        if (addrRes.rows.length === 0) {
          throw new AppError(404, 'ADDRESS_NOT_FOUND', 'Shipping address not found');
        }

        // 2. Load selected cart items from DB (never trust client prices)
        const cartRes = await tx.query<{
          id: string;
          voucher_code: string | null;
          use_reward_points: boolean;
        }>('SELECT id, voucher_code, use_reward_points FROM carts WHERE user_id = $1', [
          userId,
        ]);
        if (cartRes.rows.length === 0) {
          throw new AppError(400, 'EMPTY_CART', 'Shopping cart is empty');
        }
        const cart = cartRes.rows[0];

        const cartItemsRes = await tx.query<{
          cart_item_id: string;
          product_id: string;
          variant_id: string;
          quantity: number;
          name_id: string;
          name_en: string;
          reward_points: number;
          variant_label: string;
          unit_price: number;
          stock: number;
        }>(
          `SELECT ci.id AS cart_item_id, ci.product_id, ci.variant_id, ci.quantity,
                  p.name_id, p.name_en, p.reward_points,
                  pv.label AS variant_label, pv.price AS unit_price, pv.stock
           FROM cart_items ci
           JOIN products p ON p.id = ci.product_id
           JOIN product_variants pv ON pv.id = ci.variant_id
           WHERE ci.cart_id = $1 AND ci.is_selected = TRUE
             AND p.is_active = TRUE AND pv.is_active = TRUE`,
          [cart.id],
        );

        if (cartItemsRes.rows.length === 0) {
          throw new AppError(400, 'NO_SELECTED_ITEMS', 'No selected items in cart');
        }

        const lineItems: PricedLineItem[] = cartItemsRes.rows.map((r) => ({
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

        // 3. Atomic stock deduction (prevents overselling under concurrency)
        for (const item of lineItems) {
          const stockRes = await tx.query<{ id: string }>(
            `UPDATE product_variants
             SET stock = stock - CAST($1 AS INTEGER), updated_at = CURRENT_TIMESTAMP
             WHERE id = $2 AND stock >= CAST($1 AS INTEGER)
             RETURNING id`,
            [item.quantity, item.variantId],
          );
          if (stockRes.rows.length === 0) {
            throw new AppError(
              409,
              'INSUFFICIENT_STOCK',
              `Insufficient stock for ${item.productNameId} (${item.variantLabel})`,
            );
          }
        }

        // 4. Server-side price, voucher, shipping, and point calculation
        const effectiveVoucher =
          body.voucherCode !== undefined ? body.voucherCode : cart.voucher_code;
        const pricing = await calculateServerPricing(tx, {
          userId,
          items: lineItems,
          voucherCode: effectiveVoucher,
          useRewardPoints: body.useRewardPoints,
          courierCode: body.courierCode,
          strictVoucher: Boolean(effectiveVoucher),
        });

        if (pricing.voucherCode) {
          await tx.query(
            `UPDATE vouchers SET used_count = used_count + 1, updated_at = CURRENT_TIMESTAMP
             WHERE code = $1`,
            [pricing.voucherCode],
          );
        }

        const orderNumber = `RW-${new Date().toISOString().slice(0, 10).replace(/-/g, '')}-${crypto.randomInt(1000, 9999)}`;

        await tx.query(
          `INSERT INTO orders (
            id, order_number, user_id, address_snapshot_json, status,
            subtotal, member_discount, voucher_code, voucher_discount,
            points_redeemed, points_discount, shipping_cost, total_amount,
            estimated_points_earned, courier_code, idempotency_key
          ) VALUES ($1,$2,$3,$4,'WAITING_PAYMENT',$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15)`,
          [
            orderId,
            orderNumber,
            userId,
            JSON.stringify(addrRes.rows[0]),
            pricing.subtotal,
            pricing.memberDiscount,
            pricing.voucherCode,
            pricing.voucherDiscount,
            pricing.pointsRedeemed,
            pricing.pointsDiscount,
            pricing.shippingCost,
            pricing.totalAmount,
            pricing.estimatedPointsEarned,
            body.courierCode,
            idempotencyKey,
          ],
        );

        for (const item of pricing.items) {
          await tx.query(
            `INSERT INTO order_items (
              id, order_id, product_id, variant_id, product_name_id, product_name_en,
              variant_label, unit_price, quantity, line_total, reward_points_each
            ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11)`,
            [
              crypto.randomUUID(),
              orderId,
              item.productId,
              item.variantId,
              item.productNameId,
              item.productNameEn,
              item.variantLabel,
              item.unitPrice,
              item.quantity,
              item.lineTotal,
              item.rewardPointsEach,
            ],
          );
        }

        // 5. Deduct redeemed points atomically in point_transactions ledger
        if (pricing.pointsRedeemed > 0) {
          await applyPointTransaction(tx, {
            userId,
            orderId,
            type: 'REDEEM',
            delta: -pricing.pointsRedeemed,
            description: `Penukaran poin untuk pesanan ${orderNumber}`,
            idempotencyKey: `redeem-${orderId}`,
          });
        }

        // 6. Create initial delivery quote record
        await tx.query(
          `INSERT INTO deliveries (
            id, order_id, provider, service_name, shipping_cost,
            eta_minutes_min, eta_minutes_max, status, is_mock, history_json
          ) VALUES ($1,$2,$3,$4,$5,$6,$7,'QUOTED',TRUE,$8)`,
          [
            crypto.randomUUID(),
            orderId,
            body.courierCode,
            body.courierCode === 'grabexpress'
              ? 'GrabExpress Instant'
              : 'GoSend Instant',
            pricing.shippingCost,
            60,
            body.courierCode === 'grabexpress' ? 180 : 120,
            JSON.stringify([
              {
                status: 'QUOTED',
                timestamp: new Date().toISOString(),
                note: 'Delivery quote locked on checkout',
              },
            ]),
          ],
        );

        // 7. Clear purchased items from cart
        await tx.query(
          'DELETE FROM cart_items WHERE cart_id = $1 AND is_selected = TRUE',
          [cart.id],
        );
        await tx.query(
          'UPDATE carts SET voucher_code = NULL, use_reward_points = FALSE, updated_at = CURRENT_TIMESTAMP WHERE id = $1',
          [cart.id],
        );

        await recordAuditLog(tx, {
          actorUserId: userId,
          action: 'ORDER_CREATED',
          entityType: 'order',
          entityId: orderId,
          metadata: {
            orderNumber,
            totalAmount: pricing.totalAmount,
            pointsRedeemed: pricing.pointsRedeemed,
          },
          ipAddress: req.ip,
        });
      });

      const created = await loadOrderDetail(db, orderId, userId);
      res.status(201).json({ order: created });
    }),
  );

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const page = Math.max(1, Number(req.query.page ?? 1));
      const limit = Math.min(50, Math.max(1, Number(req.query.limit ?? 20)));
      const offset = (page - 1) * limit;

      const ordersRes = await db.query(
        `SELECT * FROM orders WHERE user_id = $1 ORDER BY created_at DESC LIMIT $2 OFFSET $3`,
        [req.auth!.sub, limit, offset],
      );
      res.json({ page, limit, orders: ordersRes.rows });
    }),
  );

  router.get(
    '/purchased-products',
    asyncHandler(async (req, res) => {
      const rows = await db.query<{ product_id: string }>(
        `SELECT DISTINCT oi.product_id
         FROM order_items oi
         JOIN orders o ON o.id = oi.order_id
         WHERE o.user_id = $1
           AND o.status IN ('PAID', 'PROCESSING', 'READY_TO_SHIP', 'OUT_FOR_DELIVERY', 'COMPLETED')`,
        [req.auth!.sub],
      );
      res.json({ productIds: rows.rows.map((r) => r.product_id) });
    }),
  );

  router.get(
    '/:id',
    asyncHandler(async (req, res) => {
      const order = await loadOrderDetail(db, String(req.params.id), req.auth!.sub);
      res.json({ order });
    }),
  );

  router.post(
    '/:id/cancel',
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const orderId = String(req.params.id);

      await db.withTransaction(async (tx) => {
        const orderRes = await tx.query<{
          id: string;
          order_number: string;
          status: string;
          points_redeemed: number;
        }>(
          'SELECT id, order_number, status, points_redeemed FROM orders WHERE id = $1 AND user_id = $2',
          [orderId, userId],
        );
        if (orderRes.rows.length === 0) {
          throw new AppError(404, 'ORDER_NOT_FOUND', 'Order not found');
        }

        const order = orderRes.rows[0];
        if (!['WAITING_PAYMENT', 'PAID'].includes(order.status)) {
          throw new AppError(
            409,
            'ORDER_CANNOT_BE_CANCELLED',
            `Order in status ${order.status} cannot be cancelled`,
          );
        }

        await tx.query(
          `UPDATE orders SET status = 'CANCELLED', updated_at = CURRENT_TIMESTAMP WHERE id = $1`,
          [orderId],
        );

        // Restore variant stock
        const items = await tx.query<{ variant_id: string; quantity: number }>(
          'SELECT variant_id, quantity FROM order_items WHERE order_id = $1',
          [orderId],
        );
        for (const item of items.rows) {
          await tx.query(
            `UPDATE product_variants SET stock = stock + CAST($1 AS INTEGER), updated_at = CURRENT_TIMESTAMP WHERE id = $2`,
            [item.quantity, item.variant_id],
          );
        }

        // Refund redeemed points if any
        if (order.points_redeemed > 0) {
          await applyPointTransaction(tx, {
            userId,
            orderId,
            type: 'REFUND',
            delta: order.points_redeemed,
            description: `Pengembalian poin pembatalan ${order.order_number}`,
            idempotencyKey: `refund-${orderId}`,
          });
        }

        await tx.query(
          `UPDATE deliveries SET status = 'CANCELLED', updated_at = CURRENT_TIMESTAMP WHERE order_id = $1`,
          [orderId],
        );

        await recordAuditLog(tx, {
          actorUserId: userId,
          action: 'ORDER_CANCELLED',
          entityType: 'order',
          entityId: orderId,
          ipAddress: req.ip,
        });
      });

      res.json({ order: await loadOrderDetail(db, orderId, userId) });
    }),
  );

  return router;
}

export async function loadOrderDetail(
  db: Database,
  orderId: string,
  userId?: string,
) {
  const orderRes = userId
    ? await db.query('SELECT * FROM orders WHERE id = $1 AND user_id = $2', [
        orderId,
        userId,
      ])
    : await db.query('SELECT * FROM orders WHERE id = $1', [orderId]);

  if (orderRes.rows.length === 0) {
    throw new AppError(404, 'ORDER_NOT_FOUND', 'Order not found');
  }
  const order = orderRes.rows[0];
  const items = await db.query('SELECT * FROM order_items WHERE order_id = $1', [
    orderId,
  ]);
  const payment = await db.query('SELECT * FROM payments WHERE order_id = $1', [
    orderId,
  ]);
  const delivery = await db.query(
    'SELECT * FROM deliveries WHERE order_id = $1',
    [orderId],
  );

  return {
    ...order,
    addressSnapshot: JSON.parse(String(order.address_snapshot_json)),
    items: items.rows,
    payment: payment.rows[0] ?? null,
    delivery: delivery.rows[0] ?? null,
  };
}
