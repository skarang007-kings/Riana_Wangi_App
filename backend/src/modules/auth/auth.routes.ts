import crypto from 'node:crypto';
import bcrypt from 'bcryptjs';
import { Router } from 'express';
import jwt, { type SignOptions } from 'jsonwebtoken';
import { z } from 'zod';
import { env } from '../../config/env.js';
import type { Database } from '../../db/database.js';
import { authenticate, type UserRole } from '../../middleware/auth.js';
import { validateBody } from '../../middleware/validate.js';
import { recordAuditLog } from '../../utils/audit.js';
import { AppError, asyncHandler } from '../../utils/errors.js';

const registerSchema = z.object({
  name: z.string().trim().min(2).max(120),
  email: z.string().trim().email().max(180),
  phone: z.string().trim().min(6).max(30).optional(),
  password: z.string().min(6).max(100),
  language: z.enum(['id', 'en']).optional(),
});

const loginSchema = z.object({
  email: z.string().trim().email(),
  password: z.string().min(1),
});

const refreshSchema = z.object({
  refreshToken: z.string().min(10),
});

const preferencesSchema = z.object({
  language: z.enum(['id', 'en']).optional(),
  notificationsEnabled: z.boolean().optional(),
});

function issueTokens(user: { id: string; email: string; role: UserRole }) {
  const accessToken = jwt.sign(
    { sub: user.id, email: user.email, role: user.role, type: 'access' },
    env.jwtAccessSecret,
    { expiresIn: env.jwtAccessExpiresIn as SignOptions['expiresIn'] },
  );
  const refreshToken = jwt.sign(
    { sub: user.id, email: user.email, role: user.role, type: 'refresh' },
    env.jwtRefreshSecret,
    { expiresIn: env.jwtRefreshExpiresIn as SignOptions['expiresIn'] },
  );
  return { accessToken, refreshToken };
}

export function createAuthRouter(db: Database): Router {
  const router = Router();

  router.post(
    '/register',
    validateBody(registerSchema),
    asyncHandler(async (req, res) => {
      const { name, email, phone, password, language } = req.body as z.infer<
        typeof registerSchema
      >;
      const normalizedEmail = email.toLowerCase();

      const existing = await db.query<{ id: string }>(
        'SELECT id FROM users WHERE LOWER(email) = $1',
        [normalizedEmail],
      );
      if (existing.rows.length > 0) {
        throw new AppError(409, 'EMAIL_EXISTS', 'Email is already registered');
      }

      const userId = crypto.randomUUID();
      const passwordHash = await bcrypt.hash(password, 10);
      const membershipCode = `RW-${new Date().getFullYear()}-${crypto.randomInt(1000, 9999)}`;

      await db.withTransaction(async (tx) => {
        await tx.query(
          `INSERT INTO users (id, name, email, phone, password_hash, role, language)
           VALUES ($1, $2, $3, $4, $5, 'customer', $6)`,
          [userId, name, normalizedEmail, phone ?? null, passwordHash, language ?? 'id'],
        );

        await tx.query(
          `INSERT INTO memberships (id, user_id, membership_code, tier_id)
           VALUES ($1, $2, $3, 'tier-regular')`,
          [crypto.randomUUID(), userId, membershipCode],
        );

        await tx.query(
          `INSERT INTO loyalty_points (id, user_id, balance, total_earned, total_redeemed)
           VALUES ($1, $2, 0, 0, 0)`,
          [crypto.randomUUID(), userId],
        );

        await tx.query(
          `INSERT INTO carts (id, user_id) VALUES ($1, $2)`,
          [crypto.randomUUID(), userId],
        );

        await recordAuditLog(tx, {
          actorUserId: userId,
          action: 'USER_REGISTERED',
          entityType: 'user',
          entityId: userId,
          ipAddress: req.ip,
        });
      });

      const tokens = issueTokens({
        id: userId,
        email: normalizedEmail,
        role: 'customer',
      });

      res.status(201).json({
        user: {
          id: userId,
          name,
          email: normalizedEmail,
          phone: phone ?? null,
          role: 'customer',
          language: language ?? 'id',
          membershipCode,
          membershipTier: 'REGULAR',
          rewardPoints: 0,
        },
        ...tokens,
      });
    }),
  );

  router.post(
    '/login',
    validateBody(loginSchema),
    asyncHandler(async (req, res) => {
      const { email, password } = req.body as z.infer<typeof loginSchema>;
      const normalizedEmail = email.toLowerCase();

      const userRes = await db.query<{
        id: string;
        name: string;
        email: string;
        phone: string | null;
        password_hash: string;
        role: UserRole;
        language: 'id' | 'en';
        is_active: boolean;
      }>('SELECT * FROM users WHERE LOWER(email) = $1', [normalizedEmail]);

      const user = userRes.rows[0];
      if (!user || !user.is_active) {
        throw new AppError(401, 'INVALID_CREDENTIALS', 'Invalid email or password');
      }

      const valid = await bcrypt.compare(password, user.password_hash);
      if (!valid) {
        throw new AppError(401, 'INVALID_CREDENTIALS', 'Invalid email or password');
      }

      const memRes = await db.query<{
        membership_code: string;
        code: string;
      }>(
        `SELECT m.membership_code, mt.code
         FROM memberships m
         JOIN membership_tiers mt ON mt.id = m.tier_id
         WHERE m.user_id = $1`,
        [user.id],
      );
      const lpRes = await db.query<{ balance: number }>(
        'SELECT balance FROM loyalty_points WHERE user_id = $1',
        [user.id],
      );

      await recordAuditLog(db, {
        actorUserId: user.id,
        action: 'USER_LOGGED_IN',
        entityType: 'user',
        entityId: user.id,
        ipAddress: req.ip,
      });

      const tokens = issueTokens({
        id: user.id,
        email: user.email,
        role: user.role,
      });

      res.json({
        user: {
          id: user.id,
          name: user.name,
          email: user.email,
          phone: user.phone,
          role: user.role,
          language: user.language,
          membershipCode: memRes.rows[0]?.membership_code ?? null,
          membershipTier: memRes.rows[0]?.code ?? null,
          rewardPoints: lpRes.rows[0]?.balance ?? 0,
        },
        ...tokens,
      });
    }),
  );

  router.post(
    '/refresh',
    validateBody(refreshSchema),
    asyncHandler(async (req, res) => {
      const { refreshToken } = req.body as z.infer<typeof refreshSchema>;
      try {
        const decoded = jwt.verify(refreshToken, env.jwtRefreshSecret) as {
          sub: string;
          email: string;
          role: UserRole;
          type: string;
        };
        if (decoded.type !== 'refresh') {
          throw new AppError(401, 'INVALID_TOKEN', 'Invalid refresh token');
        }
        const userRes = await db.query<{
          id: string;
          email: string;
          role: UserRole;
          is_active: boolean;
        }>('SELECT id, email, role, is_active FROM users WHERE id = $1', [
          decoded.sub,
        ]);
        const user = userRes.rows[0];
        if (!user || !user.is_active) {
          throw new AppError(401, 'INVALID_TOKEN', 'Account inactive');
        }
        res.json(issueTokens(user));
      } catch (err) {
        if (err instanceof AppError) throw err;
        throw new AppError(401, 'INVALID_TOKEN', 'Refresh token expired or invalid');
      }
    }),
  );

  router.get(
    '/me',
    authenticate,
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const userRes = await db.query<{
        id: string;
        name: string;
        email: string;
        phone: string | null;
        role: UserRole;
        language: 'id' | 'en';
        notifications_enabled: boolean;
      }>(
        `SELECT id, name, email, phone, role, language, notifications_enabled
         FROM users WHERE id = $1`,
        [userId],
      );
      if (userRes.rows.length === 0) {
        throw new AppError(404, 'USER_NOT_FOUND', 'User not found');
      }
      const user = userRes.rows[0];

      const memRes = await db.query<{
        membership_code: string;
        code: string;
        name_id: string;
        name_en: string;
      }>(
        `SELECT m.membership_code, mt.code, mt.name_id, mt.name_en
         FROM memberships m
         JOIN membership_tiers mt ON mt.id = m.tier_id
         WHERE m.user_id = $1`,
        [userId],
      );
      const lpRes = await db.query<{ balance: number }>(
        'SELECT balance FROM loyalty_points WHERE user_id = $1',
        [userId],
      );

      res.json({
        id: user.id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        role: user.role,
        language: user.language,
        notificationsEnabled: user.notifications_enabled,
        membershipCode: memRes.rows[0]?.membership_code ?? null,
        membershipTier: memRes.rows[0]?.code ?? null,
        membershipTierNameId: memRes.rows[0]?.name_id ?? null,
        membershipTierNameEn: memRes.rows[0]?.name_en ?? null,
        rewardPoints: lpRes.rows[0]?.balance ?? 0,
      });
    }),
  );

  router.patch(
    '/me/preferences',
    authenticate,
    validateBody(preferencesSchema),
    asyncHandler(async (req, res) => {
      const userId = req.auth!.sub;
      const body = req.body as z.infer<typeof preferencesSchema>;
      await db.query(
        `UPDATE users
         SET language = COALESCE($1, language),
             notifications_enabled = COALESCE($2, notifications_enabled),
             updated_at = CURRENT_TIMESTAMP
         WHERE id = $3`,
        [body.language ?? null, body.notificationsEnabled ?? null, userId],
      );
      res.json({ updated: true });
    }),
  );

  return router;
}
