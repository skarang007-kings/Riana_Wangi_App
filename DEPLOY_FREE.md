# Panduan Online Gratis — RIANA WANGI

Semua layanan di bawah ini memiliki **free tier (gratis tanpa biaya)** untuk membuat aplikasi RIANA WANGI bisa diakses secara online.

---

## Arsitektur Hosting Gratis

| Komponen | Layanan Gratis | File Konfigurasi |
| :--- | :--- | :--- |
| **Database PostgreSQL** | [Neon](https://neon.tech) atau [Supabase](https://supabase.com) (Free Tier) | SSL otomatis didukung di `backend/src/db/database.ts` |
| **Backend API (`backend/`)** | [Render](https://render.com) (Free Web Service) | `render.yaml`, `backend/Dockerfile`, `backend/.dockerignore` |
| **Admin Dashboard (`admin/`)** | [Vercel](https://vercel.com) (Free Hobby) atau Cloudflare Pages | `admin/vercel.json` |
| **Aplikasi Web / Mobile (`mobile/`)** | Cloudflare Pages / GitHub Pages (Web) atau file APK Release (Android) | `flutter build web` / `flutter build apk --release` |
| **Media Upload (Opsional)** | Supabase Storage / Cloudinary (Free Tier) | Gantikan penyimpanan lokal `backend/uploads/` sebelum produksi |

---

## Langkah 1 — Buat Database PostgreSQL Gratis (Neon)

1. Daftar di **https://neon.tech** (login dengan GitHub).
2. Klik **Create Project** (nama bebas, misalnya `riana-wangi`).
3. Salin **Connection String** PostgreSQL (format: `postgresql://...sslmode=require`).
4. Backend sudah otomatis menjalankan migrasi SQL saat pertama menyala (`db.runMigrations()`), jadi tabel akan langsung terbuat otomatis.

---

## Langkah 2 — Deploy Backend Gratis (Render)

1. Pastikan seluruh perubahan terbaru sudah di-push ke GitHub.
2. Daftar di **https://render.com** (login dengan GitHub).
3. Klik **New + → Blueprint**, pilih repository **`Riana-Wangi-App`**.
4. Render akan otomatis membaca `render.yaml` dan membuat service **`riana-wangi-api`** (plan: `free`, health check: `/health`).
5. Saat diminta mengisi environment variable:
   - `DATABASE_URL` → tempel Connection String dari Neon.
   - `CORS_ORIGIN` → isi URL Admin Vercel Anda nanti (misalnya `https://riana-wangi-admin.vercel.app`). Bisa diperbarui lagi setelah Langkah 3.
   - `JWT_ACCESS_SECRET`, `JWT_REFRESH_SECRET`, dan `*_WEBHOOK_SECRET` **sudah otomatis di-generate kuat** oleh Render.
6. Klik **Apply**, lalu tunggu hingga status **Live**.
7. Catat URL backend Anda, misalnya: `https://riana-wangi-api.onrender.com`.
8. Verifikasi dengan membuka `https://riana-wangi-api.onrender.com/health` di browser (harus muncul `"status": "ok"`).

> **Catatan Seed Admin Pertama Kali:** Di mode `production`, backend tidak otomatis membuat akun demo. Untuk mengisi data awal + akun admin di database Neon sekali saja dari terminal lokal Anda:
> ```powershell
> cd e:\riana-wangi\backend
> $env:DATABASE_URL="postgresql://...sslmode=require"
> $env:SEED_ADMIN_PASSWORD="GantiPasswordAdminKuat123!"
> npm.cmd run seed
> ```

---

## Langkah 3 — Deploy Admin Dashboard Gratis (Vercel)

1. Daftar di **https://vercel.com** (login dengan GitHub).
2. Klik **Add New → Project**, pilih repository **`Riana-Wangi-App`**.
3. Di bagian konfigurasi:
   - **Root Directory**: `admin`
   - **Framework Preset**: `Vite`
   - **Environment Variables**: tambahkan `VITE_API_BASE_URL` = `https://riana-wangi-api.onrender.com` (URL backend Render Anda, tanpa `/` di akhir).
4. Klik **Deploy**.
5. Setelah mendapatkan URL Vercel (misalnya `https://riana-wangi-admin.vercel.app`), kembali ke **Render → Environment** dan isi `CORS_ORIGIN` dengan URL Vercel tersebut (pisahkan dengan koma jika ada lebih dari satu domain).

---

## Langkah 4 — Build Aplikasi Pelanggan (`mobile/`) ke Backend Online

### Opsi A — APK Android (Dibagikan langsung / diinstall di HP)
```powershell
cd e:\riana-wangi\mobile
flutter build apk --release --dart-define=API_BASE_URL=https://riana-wangi-api.onrender.com
```
File APK tersedia di: `mobile\build\app\outputs\flutter-apk\app-release.apk`.

### Opsi B — Flutter Web (Deploy gratis ke Cloudflare Pages / Vercel)
```powershell
cd e:\riana-wangi\mobile
flutter build web --release --dart-define=API_BASE_URL=https://riana-wangi-api.onrender.com
```
Upload isi folder `mobile\build\web` ke **Cloudflare Pages** atau **Vercel**, lalu tambahkan domain web tersebut ke `CORS_ORIGIN` di Render.

---

## Yang Masih Perlu Akun / Biaya Nanti (Opsional Saat Siap Jualan)

- **Payment Gateway QRIS Live** (Midtrans / Xendit / Duitku): daftar akun merchant produksi (tidak ada biaya bulanan tetap, biasanya potongan per transaksi). Saat ini berjalan aman dalam `mock_qris_dev`.
- **Kurir Live** (GoSend / GrabExpress / Biteship): isi kredensial API live jika ingin booking kurir sungguhan.
- **Custom Domain** (`.com` / `.id`): opsional, awalnya sudah dapat domain HTTPS gratis dari Render dan Vercel.
- **Render Free Sleep**: layanan gratis Render akan *sleep* setelah ~15 menit tidak dipakai (request pertama setelah sleep butuh ~30–60 detik untuk bangun).
