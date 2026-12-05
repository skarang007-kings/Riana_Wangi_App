# RIANA WANGI — Phase 5: Web Admin Dashboard & Mobile Integration

## 1. Responsive Web Admin Dashboard (`admin/`)
- **Stack**: React 19 + TypeScript + Vite 6 + `lucide-react`.
- **Visual Identity**: White & Emerald Riana Wangi palette (`#168A35`, `#075B25`, `#F7F8F7`, `#FFFFFF`, `Plus Jakarta Sans`), responsive sidebar collapsing into a drawer on `< 900px` viewports, and ID/EN toggle.
- **Role-Based Access Control (RBAC)**:
  - Authenticates via `POST /api/v1/auth/login` and permits only `admin` or `staff` roles.
  - Super-admin (`admin` role) additionally accesses membership tier edits, loyalty point rule updates, and security audit logs.
- **Modules**:
  - `OverviewSection.tsx`: Total Sales, Total Transactions, Total Customers, Points Redeemed, Top Selling Products, Membership Breakdown.
  - `ProductsSection.tsx`: Product search, Create Product modal, inline variant stock adjustments (`+5` / `-1`).
  - `OrdersSection.tsx`: Status filter, inline order status updates, GoSend/GrabExpress courier dispatch (`POST /api/v1/deliveries/dispatch`), and delivery status table with explicit `Development Mock` vs `Live API` indicator.
  - `CustomersMembershipSection.tsx`: Customer directory with Membership ID, tier, points balance, lifetime spend, and editable Membership Tier thresholds/benefits.
  - `PromotionsSettingsSection.tsx`: Voucher creation & active toggle, Loyalty Point Rules form, and Security Audit Logs table.

## 2. Mobile Integration & Checkout/QRIS/Address Flows (`mobile/`)
- **`ApiClient` (`mobile/lib/data/services/api_client.dart`)**: Configurable via `--dart-define=API_BASE_URL=http://localhost:4000`, sends `Authorization: Bearer` and `Idempotency-Key` headers without embedding any backend/gateway secrets.
- **`AddressesScreen` (`mobile/lib/features/account/addresses_screen.dart`)**: Full Add / Edit / Delete / Set Primary address book persisted via `SharedPreferences` and selectable from Checkout.
- **`CheckoutPreviewScreen` & `QrisPaymentScreen` (`mobile/lib/features/checkout/`)**:
  - Connects to `/api/v1/orders` + `/api/v1/payments/qris` when `API_BASE_URL` and auth token are configured, or runs in explicit **Mode Development (Mock QRIS)** when offline.
  - Displays dynamic QRIS matrix, IDR amount, 15-minute live countdown timer, and payment status polling (`GET /api/v1/payments/:orderId/status`).

## 3. Running Admin & Mobile Connected to Backend
```bash
# 1. Start Backend (in backend/)
npm run dev

# 2. Start Admin Dashboard (in admin/)
cp .env.example .env
npm run dev

# 3. Start Mobile App connected to local API (in mobile/)
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:4000
```
