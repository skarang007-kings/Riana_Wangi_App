import crypto from 'node:crypto';
import { Router } from 'express';
import { z } from 'zod';
import type { Database } from '../../db/database.js';
import { authenticate, requireRoles } from '../../middleware/auth.js';
import { validateBody } from '../../middleware/validate.js';
import { recordAuditLog } from '../../utils/audit.js';
import { AppError, asyncHandler } from '../../utils/errors.js';
import { loadOrderDetail } from '../orders/orders.routes.js';

const createCategorySchema = z.object({
  id: z.string().trim().min(2).max(60),
  nameId: z.string().trim().min(2).max(120),
  nameEn: z.string().trim().min(2).max(120),
  groupId: z.string().trim().min(2).max(80),
  groupEn: z.string().trim().min(2).max(80),
  imageUrl: z.string().trim().min(1),
  sortOrder: z.number().int().default(0),
});

const createProductSchema = z.object({
  categoryId: z.string().min(1),
  nameId: z.string().trim().min(2).max(180),
  nameEn: z.string().trim().min(2).max(180),
  subtitleId: z.string().trim().min(2).max(200),
  subtitleEn: z.string().trim().min(2).max(200),
  descriptionId: z.string().trim().min(2),
  descriptionEn: z.string().trim().min(2),
  price: z.number().int().min(0),
  originalPrice: z.number().int().min(0).nullable().optional(),
  isBestSeller: z.boolean().default(false),
  isNewArrival: z.boolean().default(false),
  isPopular: z.boolean().default(false),
  isRecommended: z.boolean().default(false),
  rewardPoints: z.number().int().min(0).default(0),
  images: z.array(z.string().min(1)).min(1),
  variants: z
    .array(
      z.object({
        sku: z.string().trim().min(2).max(80),
        label: z.string().trim().min(1).max(80),
        price: z.number().int().min(0),
        originalPrice: z.number().int().min(0).nullable().optional(),
        stock: z.number().int().min(0),
      }),
    )
    .min(1),
});

const updateOrderStatusSchema = z.object({
  status: z.enum([
    'WAITING_PAYMENT',
    'PAID',
    'PROCESSING',
    'READY_TO_SHIP',
    'OUT_FOR_DELIVERY',
    'COMPLETED',
    'CANCELLED',
    'EXPIRED',
  ]),
});

const updateTierSchema = z.object({
  nameId: z.string().trim().min(2).optional(),
  nameEn: z.string().trim().min(2).optional(),
  minLifetimePoints: z.number().int().min(0).optional(),
  minLifetimeSpend: z.number().int().min(0).optional(),
  discountPercent: z.number().int().min(0).max(100).optional(),
  pointMultiplier: z.number().min(1).max(10).optional(),
  freeShipping: z.boolean().optional(),
});

const updatePointRulesSchema = z.object({
  idrPerPointEarned: z.number().int().min(1000).optional(),
  pointRedeemValueIdr: z.number().int().min(1).optional(),
  maxRedeemPercentOfSubtotal: z.number().int().min(0).max(100).optional(),
  pointExpiryDays: z.number().int().min(30).optional(),
  allowPointRedemption: z.boolean().optional(),
});

const createVoucherSchema = z.object({
  code: z.string().trim().min(3).max(40),
  titleId: z.string().trim().min(2).max(140),
  titleEn: z.string().trim().min(2).max(140),
  discountType: z.enum(['PERCENT', 'FIXED']),
  discountValue: z.number().int().positive(),
  maxDiscount: z.number().int().positive().nullable().optional(),
  minSubtotal: z.number().int().min(0).default(0),
  minTierCode: z.string().nullable().optional(),
});

export function createAdminRouter(db: Database): Router {
  const router = Router();
  router.use(authenticate, requireRoles(['admin', 'staff']));

  // Categories
  router.post(
    '/categories',
    validateBody(createCategorySchema),
    asyncHandler(async (req, res) => {
      const b = req.body as z.infer<typeof createCategorySchema>;
      await db.query(
        `INSERT INTO product_categories (id, name_id, name_en, group_id, group_en, image_url, sort_order)
         VALUES ($1,$2,$3,$4,$5,$6,$7)`,
        [b.id, b.nameId, b.nameEn, b.groupId, b.groupEn, b.imageUrl, b.sortOrder],
      );
      await recordAuditLog(db, {
        actorUserId: req.auth!.sub,
        action: 'ADMIN_CATEGORY_CREATED',
        entityType: 'category',
        entityId: b.id,
        ipAddress: req.ip,
      });
      res.status(201).json({ id: b.id });
    }),
  );

  // Products CRUD
  router.post(
    '/products',
    validateBody(createProductSchema),
    asyncHandler(async (req, res) => {
      const b = req.body as z.infer<typeof createProductSchema>;
      const productId = `rw-${crypto.randomUUID().slice(0, 8)}`;

      await db.withTransaction(async (tx) => {
        await tx.query(
          `INSERT INTO products (
            id, category_id, name_id, name_en, subtitle_id, subtitle_en,
            description_id, description_en, price, original_price,
            is_best_seller, is_new_arrival, is_popular, is_recommended, reward_points
          ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14,$15)`,
          [
            productId,
            b.categoryId,
            b.nameId,
            b.nameEn,
            b.subtitleId,
            b.subtitleEn,
            b.descriptionId,
            b.descriptionEn,
            b.price,
            b.originalPrice ?? null,
            b.isBestSeller,
            b.isNewArrival,
            b.isPopular,
            b.isRecommended,
            b.rewardPoints,
          ],
        );

        for (let i = 0; i < b.images.length; i++) {
          await tx.query(
            `INSERT INTO product_images (id, product_id, image_url, sort_order)
             VALUES ($1,$2,$3,$4)`,
            [crypto.randomUUID(), productId, b.images[i], i + 1],
          );
        }

        for (const v of b.variants) {
          await tx.query(
            `INSERT INTO product_variants (id, product_id, sku, label, price, original_price, stock)
             VALUES ($1,$2,$3,$4,$5,$6,$7)`,
            [
              crypto.randomUUID(),
              productId,
              v.sku,
              v.label,
              v.price,
              v.originalPrice ?? null,
              v.stock,
            ],
          );
        }

        await recordAuditLog(tx, {
          actorUserId: req.auth!.sub,
          action: 'ADMIN_PRODUCT_CREATED',
          entityType: 'product',
          entityId: productId,
          ipAddress: req.ip,
        });
      });

      res.status(201).json({ id: productId });
    }),
  );

  router.patch(
    '/variants/:variantId/stock',
    validateBody(z.object({ stock: z.number().int().min(0), price: z.number().int().min(0).optional() })),
    asyncHandler(async (req, res) => {
      const { stock, price } = req.body as { stock: number; price?: number };
      const upd = await db.query(
        `UPDATE product_variants
         SET stock = $1,
             price = COALESCE($2, price),
             updated_at = CURRENT_TIMESTAMP
         WHERE id = $3
         RETURNING *`,
        [stock, price ?? null, req.params.variantId],
      );
      if (upd.rows.length === 0) {
        throw new AppError(404, 'VARIANT_NOT_FOUND', 'Variant not found');
      }
      await recordAuditLog(db, {
        actorUserId: req.auth!.sub,
        action: 'ADMIN_STOCK_UPDATED',
        entityType: 'product_variant',
        entityId: String(req.params.variantId),
        metadata: { stock, price },
        ipAddress: req.ip,
      });
      res.json({ variant: upd.rows[0] });
    }),
  );

  router.delete(
    '/products/:id',
    requireRoles(['admin']),
    asyncHandler(async (req, res) => {
      const upd = await db.query(
        `UPDATE products SET is_active = FALSE, updated_at = CURRENT_TIMESTAMP WHERE id = $1 RETURNING id`,
        [req.params.id],
      );
      if (upd.rows.length === 0) {
        throw new AppError(404, 'PRODUCT_NOT_FOUND', 'Product not found');
      }
      await recordAuditLog(db, {
        actorUserId: req.auth!.sub,
        action: 'ADMIN_PRODUCT_ARCHIVED',
        entityType: 'product',
        entityId: String(req.params.id),
        ipAddress: req.ip,
      });
      res.json({ archived: true });
    }),
  );

  // Order Management
  router.get(
    '/orders',
    asyncHandler(async (req, res) => {
      const status = typeof req.query.status === 'string' ? req.query.status : null;
      const rows = status
        ? await db.query(
            `SELECT o.*, u.name AS customer_name, u.email AS customer_email
             FROM orders o JOIN users u ON u.id = o.user_id
             WHERE o.status = $1 ORDER BY o.created_at DESC LIMIT 100`,
            [status],
          )
        : await db.query(
            `SELECT o.*, u.name AS customer_name, u.email AS customer_email
             FROM orders o JOIN users u ON u.id = o.user_id
             ORDER BY o.created_at DESC LIMIT 100`,
          );
      res.json({ orders: rows.rows });
    }),
  );

  router.get(
    '/orders/:id',
    asyncHandler(async (req, res) => {
      res.json({ order: await loadOrderDetail(db, String(req.params.id)) });
    }),
  );

  router.patch(
    '/orders/:id/status',
    validateBody(updateOrderStatusSchema),
    asyncHandler(async (req, res) => {
      const { status } = req.body as z.infer<typeof updateOrderStatusSchema>;
      const upd = await db.query(
        `UPDATE orders SET status = $1, updated_at = CURRENT_TIMESTAMP WHERE id = $2 RETURNING *`,
        [status, req.params.id],
      );
      if (upd.rows.length === 0) {
        throw new AppError(404, 'ORDER_NOT_FOUND', 'Order not found');
      }
      await recordAuditLog(db, {
        actorUserId: req.auth!.sub,
        action: 'ADMIN_ORDER_STATUS_UPDATED',
        entityType: 'order',
        entityId: String(req.params.id),
        metadata: { status },
        ipAddress: req.ip,
      });
      res.json({ order: upd.rows[0] });
    }),
  );

  // Customer Management
  router.get(
    '/customers',
    asyncHandler(async (_req, res) => {
      const customers = await db.query(
        `SELECT u.id, u.name, u.email, u.phone, u.created_at,
                m.membership_code, mt.code AS membership_tier, m.lifetime_points, m.lifetime_spend,
                lp.balance AS current_points
         FROM users u
         LEFT JOIN memberships m ON m.user_id = u.id
         LEFT JOIN membership_tiers mt ON mt.id = m.tier_id
         LEFT JOIN loyalty_points lp ON lp.user_id = u.id
         WHERE u.role = 'customer'
         ORDER BY u.created_at DESC`,
      );
      res.json({ customers: customers.rows });
    }),
  );

  // Membership Tiers & Point Rules Management
  router.get(
    '/membership-tiers',
    asyncHandler(async (_req, res) => {
      const tiers = await db.query(
        'SELECT * FROM membership_tiers ORDER BY sort_order ASC',
      );
      res.json({ tiers: tiers.rows });
    }),
  );

  router.patch(
    '/membership-tiers/:id',
    requireRoles(['admin']),
    validateBody(updateTierSchema),
    asyncHandler(async (req, res) => {
      const b = req.body as z.infer<typeof updateTierSchema>;
      const upd = await db.query(
        `UPDATE membership_tiers
         SET name_id = COALESCE($1, name_id),
             name_en = COALESCE($2, name_en),
             min_lifetime_points = COALESCE($3, min_lifetime_points),
             min_lifetime_spend = COALESCE($4, min_lifetime_spend),
             discount_percent = COALESCE($5, discount_percent),
             point_multiplier = COALESCE($6, point_multiplier),
             free_shipping = COALESCE($7, free_shipping),
             updated_at = CURRENT_TIMESTAMP
         WHERE id = $8
         RETURNING *`,
        [
          b.nameId ?? null,
          b.nameEn ?? null,
          b.minLifetimePoints ?? null,
          b.minLifetimeSpend ?? null,
          b.discountPercent ?? null,
          b.pointMultiplier ?? null,
          b.freeShipping ?? null,
          req.params.id,
        ],
      );
      if (upd.rows.length === 0) {
        throw new AppError(404, 'TIER_NOT_FOUND', 'Membership tier not found');
      }
      await recordAuditLog(db, {
        actorUserId: req.auth!.sub,
        action: 'ADMIN_MEMBERSHIP_TIER_UPDATED',
        entityType: 'membership_tier',
        entityId: String(req.params.id),
        metadata: b,
        ipAddress: req.ip,
      });
      res.json({ tier: upd.rows[0] });
    }),
  );

  router.get(
    '/settings/point-rules',
    asyncHandler(async (_req, res) => {
      const row = await db.query<{ value_json: string }>(
        `SELECT value_json FROM app_settings WHERE key = 'point_rules'`,
      );
      res.json({
        pointRules: row.rows[0] ? JSON.parse(row.rows[0].value_json) : {},
      });
    }),
  );

  router.patch(
    '/settings/point-rules',
    requireRoles(['admin']),
    validateBody(updatePointRulesSchema),
    asyncHandler(async (req, res) => {
      const b = req.body as z.infer<typeof updatePointRulesSchema>;
      const existing = await db.query<{ value_json: string }>(
        `SELECT value_json FROM app_settings WHERE key = 'point_rules'`,
      );
      const merged = {
        ...(existing.rows[0] ? JSON.parse(existing.rows[0].value_json) : {}),
        ...b,
      };
      await db.query(
        `UPDATE app_settings SET value_json = $1, updated_by = $2, updated_at = CURRENT_TIMESTAMP WHERE key = 'point_rules'`,
        [JSON.stringify(merged), req.auth!.sub],
      );
      await recordAuditLog(db, {
        actorUserId: req.auth!.sub,
        action: 'ADMIN_POINT_RULES_UPDATED',
        entityType: 'app_settings',
        entityId: 'point_rules',
        metadata: merged,
        ipAddress: req.ip,
      });
      res.json({ pointRules: merged });
    }),
  );

  // Vouchers & Deliveries Management
  router.get(
    '/vouchers',
    asyncHandler(async (_req, res) => {
      const vouchers = await db.query(
        'SELECT * FROM vouchers ORDER BY created_at DESC',
      );
      res.json({ vouchers: vouchers.rows });
    }),
  );

  router.patch(
    '/vouchers/:id/toggle',
    asyncHandler(async (req, res) => {
      const upd = await db.query(
        `UPDATE vouchers SET is_active = NOT is_active, updated_at = CURRENT_TIMESTAMP WHERE id = $1 RETURNING *`,
        [req.params.id],
      );
      if (upd.rows.length === 0) {
        throw new AppError(404, 'VOUCHER_NOT_FOUND', 'Voucher not found');
      }
      res.json({ voucher: upd.rows[0] });
    }),
  );

  router.get(
    '/deliveries',
    asyncHandler(async (_req, res) => {
      const rows = await db.query(
        `SELECT d.*, o.order_number, o.status AS order_status
         FROM deliveries d JOIN orders o ON o.id = d.order_id
         ORDER BY d.updated_at DESC LIMIT 100`,
      );
      res.json({ deliveries: rows.rows });
    }),
  );

  router.post(
    '/vouchers',
    validateBody(createVoucherSchema),
    asyncHandler(async (req, res) => {
      const b = req.body as z.infer<typeof createVoucherSchema>;
      const id = crypto.randomUUID();
      await db.query(
        `INSERT INTO vouchers (
          id, code, title_id, title_en, discount_type, discount_value,
          max_discount, min_subtotal, min_tier_code
        ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
        [
          id,
          b.code.toUpperCase(),
          b.titleId,
          b.titleEn,
          b.discountType,
          b.discountValue,
          b.maxDiscount ?? null,
          b.minSubtotal,
          b.minTierCode ?? null,
        ],
      );
      await recordAuditLog(db, {
        actorUserId: req.auth!.sub,
        action: 'ADMIN_VOUCHER_CREATED',
        entityType: 'voucher',
        entityId: id,
        metadata: { code: b.code.toUpperCase() },
        ipAddress: req.ip,
      });
      res.status(201).json({ id, code: b.code.toUpperCase() });
    }),
  );

  // Reporting Dashboard Metrics
  router.get(
    '/reports/summary',
    asyncHandler(async (_req, res) => {
      const salesRes = await db.query<{
        total_sales: string | null;
        total_orders: string;
        total_points_redeemed: string | null;
      }>(
        `SELECT COALESCE(SUM(total_amount), 0) AS total_sales,
                COUNT(*) AS total_orders,
                COALESCE(SUM(points_redeemed), 0) AS total_points_redeemed
         FROM orders
         WHERE status IN ('PAID', 'PROCESSING', 'READY_TO_SHIP', 'OUT_FOR_DELIVERY', 'COMPLETED')`,
      );

      const custRes = await db.query<{ cnt: string }>(
        `SELECT COUNT(*) AS cnt FROM users WHERE role = 'customer'`,
      );

      const topProductsRes = await db.query<{
        product_id: string;
        product_name_id: string;
        units_sold: string;
        revenue: string;
      }>(
        `SELECT oi.product_id, oi.product_name_id,
                SUM(oi.quantity) AS units_sold,
                SUM(oi.line_total) AS revenue
         FROM order_items oi
         JOIN orders o ON o.id = oi.order_id
         WHERE o.status NOT IN ('CANCELLED', 'EXPIRED')
         GROUP BY oi.product_id, oi.product_name_id
         ORDER BY units_sold DESC
         LIMIT 5`,
      );

      const tierDistRes = await db.query<{ code: string; cnt: string }>(
        `SELECT mt.code, COUNT(*) AS cnt
         FROM memberships m
         JOIN membership_tiers mt ON mt.id = m.tier_id
         GROUP BY mt.code`,
      );

      res.json({
        totalSales: Number(salesRes.rows[0]?.total_sales ?? 0),
        totalTransactions: Number(salesRes.rows[0]?.total_orders ?? 0),
        totalCustomers: Number(custRes.rows[0]?.cnt ?? 0),
        pointsRedeemed: Number(salesRes.rows[0]?.total_points_redeemed ?? 0),
        topProducts: topProductsRes.rows.map((r) => ({
          productId: r.product_id,
          nameId: r.product_name_id,
          unitsSold: Number(r.units_sold),
          revenue: Number(r.revenue),
        })),
        membershipBreakdown: tierDistRes.rows.map((r) => ({
          tier: r.code,
          count: Number(r.cnt),
        })),
      });
    }),
  );

  router.get(
    '/reviews',
    asyncHandler(async (_req, res) => {
      const rows = await db.query<{
        id: string;
        product_id: string;
        product_name_id: string;
        product_name_en: string;
        user_id: string;
        author_name: string;
        author_email: string;
        order_id: string | null;
        rating: number;
        comment: string;
        media_json: string;
        created_at: string;
      }>(
        `SELECT r.id, r.product_id, p.name_id AS product_name_id, p.name_en AS product_name_en,
                r.user_id, u.name AS author_name, u.email AS author_email,
                r.order_id, r.rating, r.comment, r.media_json, r.created_at
         FROM product_reviews r
         JOIN products p ON p.id = r.product_id
         JOIN users u ON u.id = r.user_id
         ORDER BY r.created_at DESC
         LIMIT 100`,
      );
      res.json({
        reviews: rows.rows.map((r) => ({
          id: r.id,
          productId: r.product_id,
          productNameId: r.product_name_id,
          productNameEn: r.product_name_en,
          userId: r.user_id,
          authorName: r.author_name,
          authorEmail: r.author_email,
          verifiedPurchase: Boolean(r.order_id),
          rating: r.rating,
          comment: r.comment,
          media: JSON.parse(r.media_json || '[]'),
          createdAt: r.created_at,
        })),
      });
    }),
  );

  router.delete(
    '/reviews/:id',
    requireRoles(['admin']),
    asyncHandler(async (req, res) => {
      const del = await db.query<{ id: string; product_id: string }>(
        'DELETE FROM product_reviews WHERE id = $1 RETURNING id, product_id',
        [req.params.id],
      );
      if (del.rows.length === 0) {
        throw new AppError(404, 'REVIEW_NOT_FOUND', 'Review not found');
      }
      await recordAuditLog(db, {
        actorUserId: req.auth!.sub,
        action: 'ADMIN_REVIEW_DELETED',
        entityType: 'product_review',
        entityId: String(req.params.id),
        ipAddress: req.ip,
      });
      res.json({ deleted: true });
    }),
  );

  router.get(
    '/audit-logs',
    requireRoles(['admin']),
    asyncHandler(async (_req, res) => {
      const logs = await db.query(
        'SELECT * FROM audit_logs ORDER BY created_at DESC LIMIT 100',
      );
      res.json({ auditLogs: logs.rows });
    }),
  );

  return router;
}
