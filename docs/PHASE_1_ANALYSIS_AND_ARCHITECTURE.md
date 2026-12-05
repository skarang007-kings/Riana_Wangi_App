# RIANA WANGI — Phase 1: Project Analysis, Architecture & Roadmap

## 1. Repository Analysis
- **Workspace Status**: Fresh greenfield initialization at `C:\Users\gsscc\.gemini\antigravity\scratch\riana-wangi`.
- **Target Brand**: **RIANA WANGI** (Fragrance, Botanical Body Care, Home Scent & Personal Care Retail).
- **Target Platforms**: Android Smartphone, Apple iPhone (iOS), Android Tablet, Apple iPad (plus Chrome Web preview for rapid UI verification).
- **Primary & Secondary Languages**: Bahasa Indonesia (`id`, primary) and English (`en`, secondary).

## 2. Monorepo Structure
```text
riana-wangi/
├── mobile/                  # Flutter consumer application (Android, iOS, Tablet/iPad)
│   ├── lib/
│   │   ├── app.dart
│   │   ├── main.dart
│   │   ├── core/
│   │   │   ├── constants/
│   │   │   ├── localization/
│   │   │   ├── responsive/
│   │   │   ├── theme/
│   │   │   └── widgets/
│   │   ├── data/
│   │   │   ├── models/
│   │   │   ├── repositories/
│   │   │   └── services/
│   │   ├── state/
│   │   └── features/
│   │       ├── splash/
│   │       ├── onboarding/
│   │       ├── auth/
│   │       ├── shell/
│   │       ├── home/
│   │       ├── categories/
│   │       ├── catalog/
│   │       ├── product_detail/
│   │       ├── cart/
│   │       ├── checkout/
│   │       ├── orders/
│   │       ├── rewards/
│   │       └── account/
│   └── test/
├── backend/                 # Phase 4: Modular REST API + PostgreSQL + Payment/Delivery Adapters
├── admin/                   # Phase 4/5: Responsive Web Admin Dashboard with RBAC
└── docs/                    # Architecture, Design System, Test Reports & Config Specs
```

## 3. Technology Stack & Minimal Dependency Plan
### Mobile Application (`mobile/`)
- **Framework**: Flutter (Stable) & Dart
- **State Management**: `provider` (`ChangeNotifier`) — lightweight, zero code-generation overhead, fast builds on mid-range devices.
- **Local Persistence**: `shared_preferences` — persists shopping cart items, selected language, onboarding state, and wishlist across app restarts.
- **Image Caching**: `cached_network_image` with custom crisp fallback art/shimmer placeholders and memory cache sizing (`memCacheWidth`/`memCacheHeight`) for low-to-mid-range device smoothness.
- **Formatting**: `intl` — IDR currency formatting (`Rp 189.000`), dates, and numbers.
- **Typography**: `google_fonts` (`Plus Jakarta Sans`) with offline system sans fallback.

### Backend & Integration Architecture (Phase 4–5 Target)
- **API**: Modular REST API (TypeScript/Node.js or Go) + PostgreSQL with transactional integrity (`carts`, `orders`, `payments`, `point_transactions`, `deliveries`, `audit_logs`).
- **Security**: Argon2/bcrypt password hashing, JWT access/refresh rotation, RBAC (`customer`, `admin`, `staff`), server-side price/point calculation, webhook signature verification, idempotency keys.
- **Payment Adapter**: Dynamic QRIS via official payment gateway (secret keys stored exclusively on backend).
- **Delivery Adapter**: Modular `DeliveryProviderAdapter` interface supporting GoSend and GrabExpress (with explicit development mock indicator until credentials are configured).

## 4. Development Roadmap
1. **Phase 1 — Project Analysis & Setup**: Initialize workspace, verify Flutter SDK, establish modular monorepo & documentation.
2. **Phase 2 — UI/UX Design System**: Define tokens (colors, typography, radii, shadows, responsive breakpoints, i18n) faithful to the attached Shopify visual reference under Riana Wangi branding.
3. **Phase 3 — Consumer Frontend UI**: Build Splash, Onboarding, Login/Register, Home, Categories, Product Catalog, Product Detail, Shopping Cart, and connected 5-tab navigation (Home, Shop, Orders, Rewards, Account) + Checkout preview, with responsive phone & tablet layouts, unit/widget tests, and Chrome visual verification.
4. **Phase 4 — Backend & Database**: PostgreSQL schema, migrations, auth, catalog, cart, order, membership, point ledger, address, and admin APIs.
5. **Phase 5 — Payment, Delivery & Admin Dashboard**: QRIS webhook flow, GoSend/GrabExpress adapters, responsive web Admin Dashboard.
6. **Phase 6 — End-to-End Testing**: Cross-device (phone/tablet), security, idempotency, and checkout verification.
7. **Phase 7 — Optimization**: Asset compression, bundle size, memory profiling, and API query tuning.
