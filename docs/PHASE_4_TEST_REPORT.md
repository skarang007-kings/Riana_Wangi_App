# RIANA WANGI — Phase 4 Backend Verification & Test Report

## 1. Build & Type Safety
Executed in `backend/`:
- `npm.cmd run typecheck` (`tsc --noEmit`): **Passed** (0 errors, exit code `0`)
- `npm.cmd run build` (`tsc -p tsconfig.json`): **Passed** (compiled to `backend/dist/`, exit code `0`)

## 2. Integration Test Suite (`backend/tests/api.test.ts`)
- **Test Harness**: `tsx --test` + `supertest` + `pg-mem` initialized directly from `backend/migrations/001_initial_schema.sql` and `seedDatabase()` (note: local Docker Desktop daemon was not running on this machine, so PostgreSQL SQL compatibility was executed against in-memory `pg-mem`).
- **Result**: **8/8 tests passed** (`pass 8, fail 0`, exit code `0`):
  1. `GET /health returns ok`
  2. `registers new customer, prevents duplicate email, and logs in demo & admin users`
  3. `lists categories, filters/sorts products, and fetches product detail`
  4. `manages user addresses and primary selection`
  5. `computes cart pricing server-side, blocks overselling, and validates vouchers`
  6. `creates order idempotently, deducts stock & points, verifies QRIS webhook & awards points`
  7. `restores stock on order cancellation and enforces Admin RBAC`
  8. `exercises refresh token rotation and admin product/tier/point-rules/voucher management`

## 3. Verified Security & Financial Controls
- Passwords hashed with `bcryptjs` (`cost = 10`).
- JWT access/refresh token issuance, verification, and refresh rotation verified.
- Role-based access control (`customer` vs `admin`/`staff`) verified on `/api/v1/admin/*` and `/api/v1/deliveries/dispatch` (`403 Forbidden` for customers).
- Server-side calculation of subtotal, Silver member discount (`5%`), `WANGI15` voucher discount, shipping fee, and reward point redemption cap verified.
- Atomic variant stock check/deduction and stock restoration on cancellation verified.
- Order creation idempotency (`Idempotency-Key`) and QRIS webhook HMAC-SHA256 verification + event deduplication (`external_event_id`) verified so replayed webhooks do not double-credit loyalty points.
- QRIS and GoSend/GrabExpress adapters run with explicit `isMock: true` / `DEVELOPMENT_MOCK` indicators until live gateway credentials are added to `.env`.

## 4. Next Phase Readiness
Ready for **Phase 5 — Web Admin Dashboard (`admin/`) & Mobile/Live Gateway Integration**:
- Build responsive Web Admin Dashboard (`admin/`) connected to `/api/v1/admin/*` with RBAC login, Product/Category/Stock CRUD, Order & Delivery management, Customer/Membership/Point rules management, Promotions/Vouchers, and Reporting.
- Connect `mobile/` API client to `backend/` endpoints (replacing development-only dummy repositories once live backend URL is configured).
