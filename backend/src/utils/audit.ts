import crypto from 'node:crypto';
import type { Queryable } from '../db/database.js';

export interface AuditInput {
  actorUserId?: string | null;
  action: string;
  entityType: string;
  entityId?: string | null;
  metadata?: Record<string, unknown>;
  ipAddress?: string | null;
}

export async function recordAuditLog(
  db: Queryable,
  input: AuditInput,
): Promise<void> {
  await db.query(
    `INSERT INTO audit_logs (id, actor_user_id, action, entity_type, entity_id, metadata_json, ip_address)
     VALUES ($1, $2, $3, $4, $5, $6, $7)`,
    [
      crypto.randomUUID(),
      input.actorUserId ?? null,
      input.action,
      input.entityType,
      input.entityId ?? null,
      JSON.stringify(input.metadata ?? {}),
      input.ipAddress ?? null,
    ],
  );
}
