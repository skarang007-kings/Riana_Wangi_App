import type { NextFunction, Request, Response } from 'express';
import jwt from 'jsonwebtoken';
import { env } from '../config/env.js';
import { AppError } from '../utils/errors.js';

export type UserRole = 'customer' | 'staff' | 'admin';

export interface AuthPayload {
  sub: string;
  email: string;
  role: UserRole;
  type: 'access';
}

declare global {
  namespace Express {
    interface Request {
      auth?: AuthPayload;
    }
  }
}

export function authenticate(
  req: Request,
  _res: Response,
  next: NextFunction,
): void {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) {
    next(new AppError(401, 'UNAUTHORIZED', 'Missing or invalid Bearer token'));
    return;
  }

  const token = header.slice('Bearer '.length).trim();
  try {
    const decoded = jwt.verify(token, env.jwtAccessSecret) as AuthPayload;
    if (decoded.type !== 'access' || !decoded.sub) {
      next(new AppError(401, 'UNAUTHORIZED', 'Invalid token type'));
      return;
    }
    req.auth = decoded;
    next();
  } catch {
    next(new AppError(401, 'UNAUTHORIZED', 'Access token expired or invalid'));
  }
}

export function requireRoles(roles: UserRole[]) {
  return (req: Request, _res: Response, next: NextFunction): void => {
    if (!req.auth) {
      next(new AppError(401, 'UNAUTHORIZED', 'Authentication required'));
      return;
    }
    if (!roles.includes(req.auth.role)) {
      next(
        new AppError(
          403,
          'FORBIDDEN',
          'Insufficient permissions for this resource',
        ),
      );
      return;
    }
    next();
  };
}
