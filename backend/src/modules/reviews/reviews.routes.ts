import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Router } from 'express';
import { z } from 'zod';
import type { Database } from '../../db/database.js';
import { authenticate } from '../../middleware/auth.js';
import { validateBody } from '../../middleware/validate.js';
import { recordAuditLog } from '../../utils/audit.js';
import { AppError, asyncHandler } from '../../utils/errors.js';

export const MAX_VIDEO_DURATION_SECONDS = 10;
const MAX_IMAGE_BYTES = 5 * 1024 * 1024;
const MAX_VIDEO_BYTES = 15 * 1024 * 1024;

const ALLOWED_IMAGE_MIMES: Record<string, string> = {
  'image/jpeg': '.jpg',
  'image/jpg': '.jpg',
  'image/png': '.png',
  'image/webp': '.webp',
};

const ALLOWED_VIDEO_MIMES: Record<string, string> = {
  'video/mp4': '.mp4',
  'video/quicktime': '.mov',
  'video/webm': '.webm',
  'video/x-m4v': '.m4v',
};

const PAID_ORDER_STATUSES = [
  'PAID',
  'PROCESSING',
  'READY_TO_SHIP',
  'OUT_FOR_DELIVERY',
  'COMPLETED',
];

const mediaItemSchema = z.object({
  type: z.enum(['image', 'video']),
  url: z.string().trim().min(1).max(1024),
  mimeType: z.string().trim().max(80).optional(),
  durationSeconds: z.number().positive().optional(),
});

const createReviewSchema = z.object({
  rating: z.number().int().min(1).max(5),
  comment: z.string().trim().min(3).max(1500),
  media: z.array(mediaItemSchema).max(5).default([]),
});

const uploadMediaSchema = z.object({
  fileName: z.string().trim().min(1).max(160).optional(),
  mimeType: z.string().trim().min(3).max(80),
  dataBase64: z.string().min(4),
  durationSeconds: z.number().positive().optional(),
});

export function getUploadsDir(): string {
  const __dirname = path.dirname(fileURLToPath(import.meta.url));
  return path.resolve(__dirname, '../../../uploads');
}

/**
 * Parses MP4 `mvhd` atom duration in seconds when present in buffer.
 * Returns null if the buffer does not contain a valid `mvhd` box.
 */
export function extractMp4DurationSeconds(buf: Buffer): number | null {
  const idx = buf.indexOf('mvhd', 0, 'ascii');
  if (idx < 4 || idx + 24 > buf.length) return null;

  const version = buf.readUInt8(idx + 4);
  if (version === 0 && idx + 24 <= buf.length) {
    const timescale = buf.readUInt32BE(idx + 16);
    const duration = buf.readUInt32BE(idx + 20);
    if (timescale > 0) return duration / timescale;
  } else if (version === 1 && idx + 36 <= buf.length) {
    const timescale = buf.readUInt32BE(idx + 24);
    const durationBig = buf.readBigUInt64BE(idx + 28);
    if (timescale > 0) return Number(durationBig) / timescale;
  }
  return null;
}

export function createReviewsRouter(db: Database): Router {
  const router = Router();
  const reviewsUploadDir = path.join(getUploadsDir(), 'reviews');

  // Upload photo or <= 10s video for a review
  router.post(
    '/reviews/media',
    authenticate,
    validateBody(uploadMediaSchema),
    asyncHandler(async (req, res) => {
      const body = req.body as z.infer<typeof uploadMediaSchema>;
      const mime = body.mimeType.toLowerCase();

      const imageExt = ALLOWED_IMAGE_MIMES[mime];
      const videoExt = ALLOWED_VIDEO_MIMES[mime];
      if (!imageExt && !videoExt) {
        throw new AppError(
          400,
          'UNSUPPORTED_MEDIA_TYPE',
          'Only JPG, PNG, WEBP photos and MP4, MOV, WEBM videos are allowed',
        );
      }

      const rawBase64 = body.dataBase64.includes(',')
        ? body.dataBase64.split(',').pop() ?? ''
        : body.dataBase64;
      const buffer = Buffer.from(rawBase64, 'base64');

      if (buffer.length === 0) {
        throw new AppError(400, 'EMPTY_MEDIA', 'Uploaded media file is empty');
      }

      const isVideo = Boolean(videoExt);
      const maxBytes = isVideo ? MAX_VIDEO_BYTES : MAX_IMAGE_BYTES;
      if (buffer.length > maxBytes) {
        throw new AppError(
          400,
          'MEDIA_TOO_LARGE',
          isVideo
            ? 'Video file exceeds 15 MB limit'
            : 'Photo file exceeds 5 MB limit',
        );
      }

      let effectiveDuration: number | undefined;
      if (isVideo) {
        if (
          body.durationSeconds === undefined ||
          body.durationSeconds <= 0
        ) {
          throw new AppError(
            400,
            'VIDEO_DURATION_REQUIRED',
            'Video durationSeconds is required',
          );
        }
        if (body.durationSeconds > MAX_VIDEO_DURATION_SECONDS) {
          throw new AppError(
            400,
            'VIDEO_DURATION_EXCEEDED',
            `Video duration cannot exceed ${MAX_VIDEO_DURATION_SECONDS} seconds`,
          );
        }
        const mp4Duration = extractMp4DurationSeconds(buffer);
        if (
          mp4Duration !== null &&
          mp4Duration > MAX_VIDEO_DURATION_SECONDS + 0.5
        ) {
          throw new AppError(
            400,
            'VIDEO_DURATION_EXCEEDED',
            `Video duration (${mp4Duration.toFixed(1)}s) exceeds maximum ${MAX_VIDEO_DURATION_SECONDS} seconds`,
          );
        }
        effectiveDuration = Number(body.durationSeconds.toFixed(1));
      }

      fs.mkdirSync(reviewsUploadDir, { recursive: true });
      const ext = imageExt ?? videoExt!;
      const fileName = `${crypto.randomUUID()}${ext}`;
      fs.writeFileSync(path.join(reviewsUploadDir, fileName), buffer);

      res.status(201).json({
        media: {
          id: crypto.randomUUID(),
          type: isVideo ? 'video' : 'image',
          url: `/uploads/reviews/${fileName}`,
          mimeType: mime,
          ...(effectiveDuration !== undefined
            ? { durationSeconds: effectiveDuration }
            : {}),
        },
      });
    }),
  );

  // Public list of reviews for a product
  router.get(
    '/products/:productId/reviews',
    asyncHandler(async (req, res) => {
      const productId = String(req.params.productId);
      const prodRes = await db.query<{
        id: string;
        rating: number;
        review_count: number;
      }>(
        'SELECT id, rating, review_count FROM products WHERE id = $1 AND is_active = TRUE',
        [productId],
      );
      if (prodRes.rows.length === 0) {
        throw new AppError(404, 'PRODUCT_NOT_FOUND', 'Product not found');
      }

      const reviewsRes = await db.query<{
        id: string;
        product_id: string;
        user_id: string;
        order_id: string | null;
        rating: number;
        comment: string;
        media_json: string;
        created_at: string;
        author_name: string;
      }>(
        `SELECT r.id, r.product_id, r.user_id, r.order_id, r.rating, r.comment,
                r.media_json, r.created_at, u.name AS author_name
         FROM product_reviews r
         JOIN users u ON u.id = r.user_id
         WHERE r.product_id = $1
         ORDER BY r.created_at DESC`,
        [productId],
      );

      const distribution: Record<string, number> = {
        '5': 0,
        '4': 0,
        '3': 0,
        '2': 0,
        '1': 0,
      };
      for (const row of reviewsRes.rows) {
        const key = String(row.rating);
        if (key in distribution) {
          distribution[key] += 1;
        }
      }

      res.json({
        productId,
        averageRating: prodRes.rows[0].rating,
        reviewCount: prodRes.rows[0].review_count,
        ratingDistribution: distribution,
        reviews: reviewsRes.rows.map((r) => ({
          id: r.id,
          productId: r.product_id,
          userId: r.user_id,
          authorName: r.author_name,
          verifiedPurchase: Boolean(r.order_id),
          rating: r.rating,
          comment: r.comment,
          media: safeParseMedia(r.media_json),
          createdAt: r.created_at,
        })),
      });
    }),
  );

  // Check if current authenticated user has purchased this product and can submit a review
  router.get(
    '/products/:productId/reviews/eligibility',
    authenticate,
    asyncHandler(async (req, res) => {
      const productId = String(req.params.productId);
      const userId = req.auth!.sub;

      const purchaseRes = await db.query<{ id: string }>(
        `SELECT o.id
         FROM orders o
         JOIN order_items oi ON oi.order_id = o.id
         WHERE o.user_id = $1
           AND oi.product_id = $2
           AND o.status IN ('PAID', 'PROCESSING', 'READY_TO_SHIP', 'OUT_FOR_DELIVERY', 'COMPLETED')
         ORDER BY o.created_at DESC
         LIMIT 1`,
        [userId, productId],
      );

      const existingRes = await db.query<{
        id: string;
        rating: number;
        comment: string;
        media_json: string;
        created_at: string;
      }>(
        `SELECT id, rating, comment, media_json, created_at
         FROM product_reviews
         WHERE product_id = $1 AND user_id = $2`,
        [productId, userId],
      );

      const eligibleOrderId = purchaseRes.rows[0]?.id ?? null;
      const existing = existingRes.rows[0] ?? null;

      res.json({
        hasPurchased: Boolean(eligibleOrderId),
        alreadyReviewed: Boolean(existing),
        canReview: Boolean(eligibleOrderId) && !existing,
        eligibleOrderId,
        existingReview: existing
          ? {
              id: existing.id,
              rating: existing.rating,
              comment: existing.comment,
              media: safeParseMedia(existing.media_json),
              createdAt: existing.created_at,
            }
          : null,
      });
    }),
  );

  // Submit review (verified buyers only, video max 10 seconds)
  router.post(
    '/products/:productId/reviews',
    authenticate,
    validateBody(createReviewSchema),
    asyncHandler(async (req, res) => {
      const productId = String(req.params.productId);
      const userId = req.auth!.sub;
      const body = req.body as z.infer<typeof createReviewSchema>;

      // Validate media video durations <= 10s
      for (const item of body.media) {
        if (item.type === 'video') {
          if (
            item.durationSeconds === undefined ||
            item.durationSeconds <= 0
          ) {
            throw new AppError(
              400,
              'VIDEO_DURATION_REQUIRED',
              'Every video attachment must include durationSeconds',
            );
          }
          if (item.durationSeconds > MAX_VIDEO_DURATION_SECONDS) {
            throw new AppError(
              400,
              'VIDEO_DURATION_EXCEEDED',
              `Video duration cannot exceed ${MAX_VIDEO_DURATION_SECONDS} seconds`,
            );
          }
        }
      }

      const prodRes = await db.query<{
        id: string;
        rating: number;
        review_count: number;
      }>(
        'SELECT id, rating, review_count FROM products WHERE id = $1 AND is_active = TRUE',
        [productId],
      );
      if (prodRes.rows.length === 0) {
        throw new AppError(404, 'PRODUCT_NOT_FOUND', 'Product not found');
      }

      // Verify consumer has purchased this product
      const statusList = PAID_ORDER_STATUSES.map((s) => `'${s}'`).join(', ');
      const purchaseRes = await db.query<{ id: string }>(
        `SELECT o.id
         FROM orders o
         JOIN order_items oi ON oi.order_id = o.id
         WHERE o.user_id = $1
           AND oi.product_id = $2
           AND o.status IN (${statusList})
         ORDER BY o.created_at DESC
         LIMIT 1`,
        [userId, productId],
      );
      if (purchaseRes.rows.length === 0) {
        throw new AppError(
          403,
          'PURCHASE_REQUIRED',
          'Only customers who have purchased this product can submit a review',
        );
      }

      const existingRes = await db.query<{ id: string }>(
        'SELECT id FROM product_reviews WHERE product_id = $1 AND user_id = $2',
        [productId, userId],
      );
      if (existingRes.rows.length > 0) {
        throw new AppError(
          409,
          'REVIEW_ALREADY_EXISTS',
          'You have already reviewed this product',
        );
      }

      const reviewId = crypto.randomUUID();
      const orderId = purchaseRes.rows[0].id;
      const product = prodRes.rows[0];
      const nextCount = product.review_count + 1;
      const nextRating = Number(
        (
          (product.rating * product.review_count + body.rating) /
          nextCount
        ).toFixed(1),
      );

      await db.withTransaction(async (tx) => {
        await tx.query(
          `INSERT INTO product_reviews (
            id, product_id, user_id, order_id, rating, comment, media_json
          ) VALUES ($1, $2, $3, $4, $5, $6, $7)`,
          [
            reviewId,
            productId,
            userId,
            orderId,
            body.rating,
            body.comment,
            JSON.stringify(body.media),
          ],
        );

        await tx.query(
          `UPDATE products
           SET rating = $1, review_count = $2, updated_at = CURRENT_TIMESTAMP
           WHERE id = $3`,
          [nextRating, nextCount, productId],
        );

        await recordAuditLog(tx, {
          actorUserId: userId,
          action: 'REVIEW_CREATED',
          entityType: 'product_review',
          entityId: reviewId,
          metadata: {
            productId,
            orderId,
            rating: body.rating,
            mediaCount: body.media.length,
          },
          ipAddress: req.ip,
        });
      });

      const authorRes = await db.query<{ name: string }>(
        'SELECT name FROM users WHERE id = $1',
        [userId],
      );

      res.status(201).json({
        review: {
          id: reviewId,
          productId,
          userId,
          authorName: authorRes.rows[0]?.name ?? 'Customer',
          verifiedPurchase: true,
          rating: body.rating,
          comment: body.comment,
          media: body.media,
          createdAt: new Date().toISOString(),
        },
        productRating: nextRating,
        reviewCount: nextCount,
      });
    }),
  );

  return router;
}

function safeParseMedia(raw: string): Array<{
  type: 'image' | 'video';
  url: string;
  durationSeconds?: number;
  mimeType?: string;
}> {
  try {
    const parsed = JSON.parse(raw);
    return Array.isArray(parsed) ? parsed : [];
  } catch {
    return [];
  }
}
