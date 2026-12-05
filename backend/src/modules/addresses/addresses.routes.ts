import crypto from 'node:crypto';
import { Router } from 'express';
import { z } from 'zod';
import type { Database } from '../../db/database.js';
import { authenticate } from '../../middleware/auth.js';
import { validateBody } from '../../middleware/validate.js';
import { AppError, asyncHandler } from '../../utils/errors.js';

const addressSchema = z.object({
  recipientName: z.string().trim().min(2).max(120),
  phone: z.string().trim().min(6).max(30),
  province: z.string().trim().min(2).max(100),
  city: z.string().trim().min(2).max(100),
  district: z.string().trim().min(2).max(100),
  subdistrict: z.string().trim().min(2).max(100),
  postalCode: z.string().trim().min(4).max(12),
  addressDetail: z.string().trim().min(5).max(300),
  landmark: z.string().trim().max(160).optional().nullable(),
  latitude: z.number().min(-90).max(90).optional().nullable(),
  longitude: z.number().min(-180).max(180).optional().nullable(),
  isPrimary: z.boolean().optional(),
});

export function createAddressesRouter(db: Database): Router {
  const router = Router();
  router.use(authenticate);

  router.get(
    '/',
    asyncHandler(async (req, res) => {
      const result = await db.query(
        `SELECT * FROM user_addresses
         WHERE user_id = $1
         ORDER BY is_primary DESC, created_at DESC`,
        [req.auth!.sub],
      );
      res.json({ addresses: result.rows });
    }),
  );

  router.post(
    '/',
    validateBody(addressSchema),
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const body = req.body as z.infer<typeof addressSchema>;
      const id = crypto.randomUUID();

      await db.withTransaction(async (tx) => {
        const countRes = await tx.query<{ cnt: string }>(
          'SELECT COUNT(*) AS cnt FROM user_addresses WHERE user_id = $1',
          [userId],
        );
        const makePrimary =
          body.isPrimary === true || Number(countRes.rows[0]?.cnt ?? 0) === 0;

        if (makePrimary) {
          await tx.query(
            'UPDATE user_addresses SET is_primary = FALSE WHERE user_id = $1',
            [userId],
          );
        }

        await tx.query(
          `INSERT INTO user_addresses (
            id, user_id, recipient_name, phone, province, city, district, subdistrict,
            postal_code, address_detail, landmark, latitude, longitude, is_primary
          ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14)`,
          [
            id,
            userId,
            body.recipientName,
            body.phone,
            body.province,
            body.city,
            body.district,
            body.subdistrict,
            body.postalCode,
            body.addressDetail,
            body.landmark ?? null,
            body.latitude ?? null,
            body.longitude ?? null,
            makePrimary,
          ],
        );
      });

      const created = await db.query(
        'SELECT * FROM user_addresses WHERE id = $1',
        [id],
      );
      res.status(201).json({ address: created.rows[0] });
    }),
  );

  router.patch(
    '/:id',
    validateBody(addressSchema.partial()),
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const body = req.body as Partial<z.infer<typeof addressSchema>>;

      const existing = await db.query<{ id: string }>(
        'SELECT id FROM user_addresses WHERE id = $1 AND user_id = $2',
        [req.params.id, userId],
      );
      if (existing.rows.length === 0) {
        throw new AppError(404, 'ADDRESS_NOT_FOUND', 'Address not found');
      }

      await db.withTransaction(async (tx) => {
        if (body.isPrimary) {
          await tx.query(
            'UPDATE user_addresses SET is_primary = FALSE WHERE user_id = $1',
            [userId],
          );
        }

        await tx.query(
          `UPDATE user_addresses
           SET recipient_name = COALESCE($1, recipient_name),
               phone = COALESCE($2, phone),
               province = COALESCE($3, province),
               city = COALESCE($4, city),
               district = COALESCE($5, district),
               subdistrict = COALESCE($6, subdistrict),
               postal_code = COALESCE($7, postal_code),
               address_detail = COALESCE($8, address_detail),
               landmark = COALESCE($9, landmark),
               latitude = COALESCE($10, latitude),
               longitude = COALESCE($11, longitude),
               is_primary = COALESCE($12, is_primary),
               updated_at = CURRENT_TIMESTAMP
           WHERE id = $13 AND user_id = $14`,
          [
            body.recipientName ?? null,
            body.phone ?? null,
            body.province ?? null,
            body.city ?? null,
            body.district ?? null,
            body.subdistrict ?? null,
            body.postalCode ?? null,
            body.addressDetail ?? null,
            body.landmark ?? null,
            body.latitude ?? null,
            body.longitude ?? null,
            body.isPrimary ?? null,
            req.params.id,
            userId,
          ],
        );
      });

      const updated = await db.query(
        'SELECT * FROM user_addresses WHERE id = $1',
        [req.params.id],
      );
      res.json({ address: updated.rows[0] });
    }),
  );

  router.post(
    '/:id/primary',
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const existing = await db.query<{ id: string }>(
        'SELECT id FROM user_addresses WHERE id = $1 AND user_id = $2',
        [req.params.id, userId],
      );
      if (existing.rows.length === 0) {
        throw new AppError(404, 'ADDRESS_NOT_FOUND', 'Address not found');
      }

      await db.withTransaction(async (tx) => {
        await tx.query(
          'UPDATE user_addresses SET is_primary = FALSE WHERE user_id = $1',
          [userId],
        );
        await tx.query(
          'UPDATE user_addresses SET is_primary = TRUE, updated_at = CURRENT_TIMESTAMP WHERE id = $1',
          [req.params.id],
        );
      });

      res.json({ primaryAddressId: req.params.id });
    }),
  );

  router.delete(
    '/:id',
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const del = await db.query(
        'DELETE FROM user_addresses WHERE id = $1 AND user_id = $2 RETURNING id',
        [req.params.id, userId],
      );
      if (del.rows.length === 0) {
        throw new AppError(404, 'ADDRESS_NOT_FOUND', 'Address not found');
      }
      res.json({ deleted: true });
    }),
  );

  return router;
}
