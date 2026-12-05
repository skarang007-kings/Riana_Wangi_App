import { Router, type Request } from 'express';
import { z } from 'zod';
import {
  getDeliveryAdapter,
  type DeliveryProviderCode,
} from '../../adapters/delivery.adapter.js';
import type { Database } from '../../db/database.js';
import { authenticate, requireRoles } from '../../middleware/auth.js';
import { validateBody } from '../../middleware/validate.js';
import { getShippingRules } from '../../services/settings.service.js';
import { recordAuditLog } from '../../utils/audit.js';
import { AppError, asyncHandler } from '../../utils/errors.js';

const quoteSchema = z.object({
  provider: z.enum(['gosend', 'grabexpress']),
  addressId: z.string().min(1),
  subtotal: z.number().int().min(0).default(0),
});

const dispatchSchema = z.object({
  orderId: z.string().min(1),
});

const deliveryWebhookSchema = z.object({
  trackingNumber: z.string().min(1),
  status: z.enum(['PICKING_UP', 'IN_TRANSIT', 'DELIVERED', 'CANCELLED']),
  courierName: z.string().optional(),
  courierPhone: z.string().optional(),
  note: z.string().optional(),
});

export function createDeliveriesRouter(db: Database): Router {
  const router = Router();

  router.post(
    '/quote',
    authenticate,
    validateBody(quoteSchema),
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const body = req.body as z.infer<typeof quoteSchema>;

      const addrRes = await db.query<{
        postal_code: string;
        city: string;
      }>(
        'SELECT postal_code, city FROM user_addresses WHERE id = $1 AND user_id = $2',
        [body.addressId, userId],
      );
      if (addrRes.rows.length === 0) {
        throw new AppError(404, 'ADDRESS_NOT_FOUND', 'Address not found');
      }

      const memRes = await db.query<{ free_shipping: boolean }>(
        `SELECT mt.free_shipping FROM memberships m
         JOIN membership_tiers mt ON mt.id = m.tier_id
         WHERE m.user_id = $1`,
        [userId],
      );

      const rules = await getShippingRules(db);
      const freeEligible =
        Boolean(memRes.rows[0]?.free_shipping) ||
        body.subtotal >= rules.freeShippingMinSubtotal;

      const baseFee =
        body.provider === 'grabexpress'
          ? rules.grabExpressBaseFee
          : rules.gosendBaseFee;

      const adapter = getDeliveryAdapter(body.provider);
      const quote = await adapter.getQuote(
        {
          destinationPostalCode: addrRes.rows[0].postal_code,
          destinationCity: addrRes.rows[0].city,
          subtotal: body.subtotal,
          freeShippingEligible: freeEligible,
        },
        baseFee,
      );

      res.json({ quote });
    }),
  );

  router.post(
    '/dispatch',
    authenticate,
    requireRoles(['admin', 'staff']),
    validateBody(dispatchSchema),
    asyncHandler(async (req, res) => {
      const { orderId } = req.body as z.infer<typeof dispatchSchema>;

      const orderRes = await db.query<{
        id: string;
        order_number: string;
        status: string;
        address_snapshot_json: string;
        courier_code: DeliveryProviderCode;
      }>(
        'SELECT id, order_number, status, address_snapshot_json, courier_code FROM orders WHERE id = $1',
        [orderId],
      );
      if (orderRes.rows.length === 0) {
        throw new AppError(404, 'ORDER_NOT_FOUND', 'Order not found');
      }
      const order = orderRes.rows[0];
      if (!['PAID', 'PROCESSING', 'READY_TO_SHIP'].includes(order.status)) {
        throw new AppError(
          409,
          'ORDER_NOT_READY',
          `Cannot dispatch order in status ${order.status}`,
        );
      }

      const addr = JSON.parse(order.address_snapshot_json) as {
        recipient_name: string;
        phone: string;
        address_detail: string;
      };

      const adapter = getDeliveryAdapter(order.courier_code);
      const booked = await adapter.dispatch({
        orderNumber: order.order_number,
        recipientName: addr.recipient_name,
        recipientPhone: addr.phone,
        addressLine: addr.address_detail,
      });

      await db.withTransaction(async (tx) => {
        const delRes = await tx.query<{ history_json: string }>(
          'SELECT history_json FROM deliveries WHERE order_id = $1',
          [order.id],
        );
        const history = JSON.parse(delRes.rows[0]?.history_json ?? '[]') as Array<
          Record<string, unknown>
        >;
        history.push({
          status: booked.status,
          timestamp: new Date().toISOString(),
          note: `Booked via ${order.courier_code}`,
        });

        await tx.query(
          `UPDATE deliveries
           SET tracking_number = $1,
               courier_name = $2,
               courier_phone = $3,
               status = $4,
               is_mock = $5,
               history_json = $6,
               updated_at = CURRENT_TIMESTAMP
           WHERE order_id = $7`,
          [
            booked.trackingNumber,
            booked.courierName,
            booked.courierPhone,
            booked.status,
            booked.isMock,
            JSON.stringify(history),
            order.id,
          ],
        );

        await tx.query(
          `UPDATE orders SET status = 'OUT_FOR_DELIVERY', updated_at = CURRENT_TIMESTAMP WHERE id = $1`,
          [order.id],
        );

        await recordAuditLog(tx, {
          actorUserId: req.auth!.sub,
          action: 'DELIVERY_DISPATCHED',
          entityType: 'delivery',
          entityId: order.id,
          metadata: { ...booked },
          ipAddress: req.ip,
        });
      });

      const updated = await db.query(
        'SELECT * FROM deliveries WHERE order_id = $1',
        [order.id],
      );
      res.json({ delivery: updated.rows[0] });
    }),
  );

  router.get(
    '/:orderId',
    authenticate,
    asyncHandler(async (req, res) => {
      const delRes = await db.query(
        `SELECT d.* FROM deliveries d
         JOIN orders o ON o.id = d.order_id
         WHERE d.order_id = $1 AND (o.user_id = $2 OR $3 IN ('admin', 'staff'))`,
        [req.params.orderId, req.auth!.sub, req.auth!.role],
      );
      if (delRes.rows.length === 0) {
        throw new AppError(404, 'DELIVERY_NOT_FOUND', 'Delivery record not found');
      }
      const row = delRes.rows[0];
      res.json({
        delivery: {
          ...row,
          history: JSON.parse(String(row.history_json ?? '[]')),
        },
      });
    }),
  );

  router.post(
    '/webhook/:provider',
    validateBody(deliveryWebhookSchema),
    asyncHandler(async (req: Request & { rawBody?: string }, res) => {
      const provider = req.params.provider;
      if (provider !== 'gosend' && provider !== 'grabexpress') {
        throw new AppError(400, 'INVALID_PROVIDER', 'Unsupported courier provider');
      }

      const adapter = getDeliveryAdapter(provider);
      const rawBody = req.rawBody ?? JSON.stringify(req.body);
      if (!adapter.verifyWebhookSignature(rawBody, req.header('X-Webhook-Signature'))) {
        throw new AppError(
          401,
          'INVALID_WEBHOOK_SIGNATURE',
          'Delivery webhook signature verification failed',
        );
      }

      const payload = req.body as z.infer<typeof deliveryWebhookSchema>;
      await db.withTransaction(async (tx) => {
        const delRes = await tx.query<{
          id: string;
          order_id: string;
          history_json: string;
        }>(
          'SELECT id, order_id, history_json FROM deliveries WHERE tracking_number = $1 AND provider = $2',
          [payload.trackingNumber, provider],
        );
        if (delRes.rows.length === 0) {
          throw new AppError(404, 'DELIVERY_NOT_FOUND', 'Tracking number not found');
        }
        const del = delRes.rows[0];
        const history = JSON.parse(del.history_json ?? '[]') as Array<
          Record<string, unknown>
        >;
        history.push({
          status: payload.status,
          timestamp: new Date().toISOString(),
          note: payload.note ?? `Status updated to ${payload.status}`,
        });

        await tx.query(
          `UPDATE deliveries
           SET status = $1,
               courier_name = COALESCE($2, courier_name),
               courier_phone = COALESCE($3, courier_phone),
               history_json = $4,
               updated_at = CURRENT_TIMESTAMP
           WHERE id = $5`,
          [
            payload.status,
            payload.courierName ?? null,
            payload.courierPhone ?? null,
            JSON.stringify(history),
            del.id,
          ],
        );

        if (payload.status === 'DELIVERED') {
          await tx.query(
            `UPDATE orders SET status = 'COMPLETED', updated_at = CURRENT_TIMESTAMP WHERE id = $1`,
            [del.order_id],
          );
        }
      });

      res.json({ updated: true });
    }),
  );

  return router;
}
