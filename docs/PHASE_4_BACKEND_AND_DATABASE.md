# RIANA WANGI — Phase 4: Backend & PostgreSQL Architecture

## 1. Module Structure (`backend/`)
- `migrations/001_initial_schema.sql`: Complete 23-table PostgreSQL schema with foreign keys, check constraints, unique idempotency keys, and indexes.
- `src/db/`: `database.ts` (`pg` pool + `withTransaction` helper), `migrate.ts`, `seedData.ts`, `seed.ts`.
- `src/middleware/`: `auth.ts` (JWT Bearer authentication + `requireRoles` RBAC), `validate.ts` (Zod payload/query validation).
- `src/services/`: `settings.service.ts` (dynamic `app_settings` loader), `pricing.service.ts` (server-side subtotal, tier discount, voucher evaluation, shipping, point redemption), `points.service.ts` (idempotent point ledger & automatic membership tier upgrades).
- `src/adapters/`:
  - `qris.adapter.ts`: `DynamicQrisAdapter` (`QrisGatewayAdapter` interface) with HMAC-SHA256 webhook verification. Runs in explicit `mock_qris_dev` mode (`isMock: true`) until `QRIS_GATEWAY_BASE_URL` and `QRIS_GATEWAY_SERVER_KEY` are configured.
  - `delivery.adapter.ts`: `GoSendAdapter` & `GrabExpressAdapter` (`DeliveryProviderAdapter` interface) with explicit `DEVELOPMENT_MOCK` indicator (`isMock: true`) until official courier credentials are configured.
- `src/modules/`:
  - `auth/auth.routes.ts` (`/api/v1/auth`)
  - `catalog/catalog.routes.ts` (`/api/v1/categories`, `/api/v1/products`, `/api/v1/promotions`)
  - `cart/cart.routes.ts` (`/api/v1/cart`)
  - `addresses/addresses.routes.ts` (`/api/v1/addresses`)
  - `orders/orders.routes.ts` (`/api/v1/orders`)
  - `membership/membership.routes.ts` (`/api/v1/membership`, `/api/v1/points`, `/api/v1/notifications`)
  - `payments/payments.routes.ts` (`/api/v1/payments`)
  - `deliveries/deliveries.routes.ts` (`/api/v1/deliveries`)
  - `admin/admin.routes.ts` (`/api/v1/admin/*`, RBAC `admin` / `staff`)

## 2. Database Tables (23 Core Tables)
`users`, `admin_users`, `user_addresses`, `product_categories`, `products`, `product_images`, `product_variants`, `carts`, `cart_items`, `membership_tiers`, `memberships`, `loyalty_points`, `point_transactions`, `vouchers`, `promotions`, `orders`, `order_items`, `payments`, `payment_transactions`, `deliveries`, `notifications`, `app_settings`, `audit_logs`.

## 3. Environment & Secret Configuration (`backend/.env.example`)
All credentials and secrets stay strictly on the backend (never in `mobile/`):
- **Database**: `DATABASE_URL` (local Docker Compose provided in `backend/docker-compose.yml`)
- **JWT**: `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`, `JWT_ACCESS_EXPIRES_IN`, `JWT_REFRESH_EXPIRES_IN`
- **QRIS Gateway**: `QRIS_GATEWAY_PROVIDER`, `QRIS_GATEWAY_BASE_URL`, `QRIS_GATEWAY_SERVER_KEY`, `QRIS_WEBHOOK_SECRET`
- **Delivery APIs**: `GOSEND_API_BASE_URL`, `GOSEND_CLIENT_ID`, `GOSEND_PASS_KEY`, `GOSEND_WEBHOOK_SECRET`, `GRABEXPRESS_API_BASE_URL`, `GRABEXPRESS_CLIENT_ID`, `GRABEXPRESS_CLIENT_SECRET`, `GRABEXPRESS_WEBHOOK_SECRET`

## 4. Running Locally
```bash
cd backend
cp .env.example .env
docker compose up -d
npm install
npm run migrate
npm run seed
npm run dev
```
