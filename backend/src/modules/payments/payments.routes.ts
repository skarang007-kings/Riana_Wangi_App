import crypto from 'node:crypto';
import { Router, type Request } from 'express';
import { z } from 'zod';
import { DynamicQrisAdapter } from '../../adapters/qris.adapter.js';
import type { Database } from '../../db/database.js';
import { authenticate } from '../../middleware/auth.js';
import { validateBody } from '../../middleware/validate.js';
import {
  applyPointTransaction,
  recordOrderCompletionMembershipProgress,
} from '../../services/points.service.js';
import { getPaymentConfig } from '../../services/settings.service.js';
import { recordAuditLog } from '../../utils/audit.js';
import { AppError, asyncHandler } from '../../utils/errors.js';

const createQrisSchema = z.object({
  orderId: z.string().min(1),
  idempotencyKey: z.string().trim().min(8).max(120).optional(),
});

const webhookSchema = z.object({
  eventId: z.string().min(1),
  orderId: z.string().min(1),
  status: z.enum(['PAID', 'FAILED', 'EXPIRED']),
  paidAmount: z.number().int().nonnegative(),
  externalReference: z.string().optional(),
});

export function createPaymentsRouter(db: Database): Router {
  const router = Router();
  const qrisAdapter = new DynamicQrisAdapter();

  router.post(
    '/qris',
    authenticate,
    validateBody(createQrisSchema),
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const body = req.body as z.infer<typeof createQrisSchema>;
      const idempotencyKey =
        req.header('Idempotency-Key')?.trim() ||
        body.idempotencyKey ||
        `qris-${body.orderId}`;

      // Duplicate payment protection
      const existingByOrder = await db.query(
        'SELECT * FROM payments WHERE order_id = $1 OR idempotency_key = $2',
        [body.orderId, idempotencyKey],
      );
      if (existingByOrder.rows.length > 0) {
        const p = existingByOrder.rows[0];
        res.status(200).json({ deduplicated: true, payment: p });
        return;
      }

      const orderRes = await db.query<{
        id: string;
        order_number: string;
        user_id: string;
        status: string;
        total_amount: number;
      }>(
        'SELECT id, order_number, user_id, status, total_amount FROM orders WHERE id = $1 AND user_id = $2',
        [body.orderId, userId],
      );
      if (orderRes.rows.length === 0) {
        throw new AppError(404, 'ORDER_NOT_FOUND', 'Order not found');
      }
      const order = orderRes.rows[0];
      if (order.status !== 'WAITING_PAYMENT') {
        throw new AppError(
          409,
          'ORDER_NOT_PAYABLE',
          `Order status ${order.status} does not accept new payment`,
        );
      }

      const config = await getPaymentConfig(db);
      const expiresAt = new Date(
        Date.now() + config.qrisExpiryMinutes * 60_000,
      );

      const qris = await qrisAdapter.createDynamicQris({
        orderId: order.id,
        orderNumber: order.order_number,
        amount: order.total_amount,
        expiresAt,
      });

      const paymentId = crypto.randomUUID();
      await db.withTransaction(async (tx) => {
        await tx.query(
          `INSERT INTO payments (
            id, order_id, provider, payment_method, amount, status,
            qris_payload, qris_image_url, external_reference, is_mock, expires_at, idempotency_key
          ) VALUES ($1,$2,$3,'QRIS',$4,'PENDING',$5,$6,$7,$8,$9,$10)`,
          [
            paymentId,
            order.id,
            qris.provider,
            order.total_amount,
            qris.qrisPayload,
            qris.qrisImageUrl,
            qris.externalReference,
            qris.isMock,
            expiresAt.toISOString(),
            idempotencyKey,
          ],
        );

        await tx.query(
          `INSERT INTO payment_transactions (
            id, payment_id, event_type, status, raw_payload_json, signature_verified
          ) VALUES ($1,$2,'QRIS_CREATED','PENDING',$3,TRUE)`,
          [crypto.randomUUID(), paymentId, JSON.stringify(qris)],
        );

        await recordAuditLog(tx, {
          actorUserId: userId,
          action: 'PAYMENT_QRIS_CREATED',
          entityType: 'payment',
          entityId: paymentId,
          metadata: {
            orderId: order.id,
            amount: order.total_amount,
            isMock: qris.isMock,
          },
          ipAddress: req.ip,
        });
      });

      const created = await db.query('SELECT * FROM payments WHERE id = $1', [
        paymentId,
      ]);
      res.status(201).json({ payment: created.rows[0] });
    }),
  );

  router.get(
    '/:orderId/status',
    authenticate,
    asyncHandler(async (req, res) => {
      const paymentRes = await db.query<{
        id: string;
        order_id: string;
        status: string;
        amount: number;
        qris_payload: string;
        is_mock: boolean;
        expires_at: string;
        paid_at: string | null;
      }>(
        `SELECT p.* FROM payments p
         JOIN orders o ON o.id = p.order_id
         WHERE p.order_id = $1 AND o.user_id = $2`,
        [req.params.orderId, req.auth!.sub],
      );
      if (paymentRes.rows.length === 0) {
        throw new AppError(404, 'PAYMENT_NOT_FOUND', 'Payment not found');
      }
      res.json({ payment: paymentRes.rows[0] });
    }),
  );

  router.post(
    '/webhook/qris',
    validateBody(webhookSchema),
    asyncHandler(async (req: Request & { rawBody?: string }, res) => {
      const rawBody = req.rawBody ?? JSON.stringify(req.body);
      const signature = req.header('X-Webhook-Signature');

      if (!qrisAdapter.verifyWebhookSignature(rawBody, signature)) {
        throw new AppError(
          401,
          'INVALID_WEBHOOK_SIGNATURE',
          'QRIS webhook signature verification failed',
        );
      }

      const payload = req.body as z.infer<typeof webhookSchema>;

      const result = await db.withTransaction(async (tx) => {
        // Idempotent event check
        const existingEvent = await tx.query<{ id: string }>(
          'SELECT id FROM payment_transactions WHERE external_event_id = $1',
          [payload.eventId],
        );
        if (existingEvent.rows.length > 0) {
          return { deduplicated: true, status: payload.status };
        }

        const payRes = await tx.query<{
          id: string;
          order_id: string;
          amount: number;
          status: string;
        }>('SELECT id, order_id, amount, status FROM payments WHERE order_id = $1', [
          payload.orderId,
        ]);
        if (payRes.rows.length === 0) {
          throw new AppError(404, 'PAYMENT_NOT_FOUND', 'Payment record not found');
        }
        const payment = payRes.rows[0];

        if (payload.status === 'PAID' && payload.paidAmount !== payment.amount) {
          throw new AppError(
            400,
            'AMOUNT_MISMATCH',
            'Webhook paidAmount does not match expected order total',
          );
        }

        await tx.query(
          `INSERT INTO payment_transactions (
            id, payment_id, event_type, external_event_id, status, raw_payload_json, signature_verified
          ) VALUES ($1,$2,'WEBHOOK',$3,$4,$5,TRUE)`,
          [
            crypto.randomUUID(),
            payment.id,
            payload.eventId,
            payload.status,
            JSON.stringify(payload),
          ],
        );

        // Do not downgrade an already PAID payment
        if (payment.status === 'PAID') {
          return { deduplicated: true, status: 'PAID' };
        }

        const paidAtValue =
          payload.status === 'PAID' ? new Date().toISOString() : null;
        await tx.query(
          `UPDATE payments
           SET status = $1,
               paid_at = COALESCE($2, paid_at),
               updated_at = CURRENT_TIMESTAMP
           WHERE id = $3`,
          [payload.status, paidAtValue, payment.id],
        );

        const orderRes = await tx.query<{
          id: string;
          order_number: string;
          user_id: string;
          total_amount: number;
          estimated_points_earned: number;
        }>(
          'SELECT id, order_number, user_id, total_amount, estimated_points_earned FROM orders WHERE id = $1',
          [payment.order_id],
        );
        const order = orderRes.rows[0];

        if (payload.status === 'PAID') {
          await tx.query(
            `UPDATE orders SET status = 'PAID', updated_at = CURRENT_TIMESTAMP WHERE id = $1`,
            [order.id],
          );

          if (order.estimated_points_earned > 0) {
            await applyPointTransaction(tx, {
              userId: order.user_id,
              orderId: order.id,
              type: 'EARN',
              delta: order.estimated_points_earned,
              description: `Poin reward pesanan ${order.order_number}`,
              idempotencyKey: `earn-${order.id}`,
            });
          }

          await recordOrderCompletionMembershipProgress(tx, {
            userId: order.user_id,
            orderTotalAmount: order.total_amount,
            earnedPoints: order.estimated_points_earned,
          });
        } else if (payload.status === 'EXPIRED') {
          await tx.query(
            `UPDATE orders SET status = 'EXPIRED', updated_at = CURRENT_TIMESTAMP WHERE id = $1 AND status = 'WAITING_PAYMENT'`,
            [order.id],
          );
        }

        await recordAuditLog(tx, {
          actorUserId: order.user_id,
          action: `PAYMENT_WEBHOOK_${payload.status}`,
          entityType: 'payment',
          entityId: payment.id,
          metadata: { orderId: order.id, eventId: payload.eventId },
        });

        return { deduplicated: false, status: payload.status };
      });

      res.json(result);
    }),
  );

  return router;
}
