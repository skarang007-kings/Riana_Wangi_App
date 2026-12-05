# RIANA WANGI — Premium E-Commerce Platform

Aplikasi e-commerce profesional untuk brand **RIANA WANGI** (Android, iOS, Tablet/iPad, dan Web Admin).

## Struktur Proyek
- `mobile/` — Aplikasi konsumen berbasis **Flutter & Dart** (Android, iOS, Tablet/iPad).
- `backend/` — *(Phase 4)* Modular REST API + PostgreSQL + Payment & Delivery Adapters.
- `admin/` — *(Phase 4–5)* Responsive Web Admin Dashboard dengan Role-Based Access Control.
- `docs/` — Dokumentasi arsitektur, design system, roadmap, dan laporan hasil pengujian per tahap.

## Cara Menjalankan Aplikasi Mobile (Phase 1–3)
```bash
cd mobile
flutter pub get
flutter test
flutter run -d chrome
```
Atau jalankan di perangkat/emulator Android & iOS:
```bash
flutter run
```

## Dokumentasi Tahap Pengembangan
- [Phase 1: Project Analysis & Architecture](docs/PHASE_1_ANALYSIS_AND_ARCHITECTURE.md)
- [Phase 2: UI/UX Design System](docs/PHASE_2_DESIGN_SYSTEM.md)
- [Phase 3: Test & Verification Report](docs/PHASE_3_TEST_REPORT.md)
- [Phase 4: Backend & PostgreSQL Architecture](docs/PHASE_4_BACKEND_AND_DATABASE.md)
- [Phase 4: Backend Test & Verification Report](docs/PHASE_4_TEST_REPORT.md)
- [Phase 5: Admin Dashboard & Mobile Integration](docs/PHASE_5_ADMIN_AND_INTEGRATION.md)
- [Phase 5: Phase 5 Test & Verification Report](docs/PHASE_5_TEST_REPORT.md)
