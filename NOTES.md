# Catatan & Tutorial Menjalankan dan Menggunakan Aplikasi RIANA WANGI

Dokumen ini berisi panduan ringkas untuk menjalankan seluruh komponen proyek **RIANA WANGI** (`backend/`, `admin/`, dan `mobile/`) serta tutorial penggunaan fitur utamanya.

---

## 1. Ringkasan Komponen Proyek

| Folder | Teknologi | Port Default | Fungsi |
| :--- | :--- | :--- | :--- |
| `backend/` | Node.js, Express, TypeScript, PostgreSQL | `4000` | REST API, autentikasi JWT, keranjang, pesanan, QRIS adapter, kurir adapter, poin & admin RBAC |
| `admin/` | React 19, TypeScript, Vite 6 | `3000` | Web Admin Dashboard untuk manajemen produk, pesanan, kurir, ulasan, member, voucher & pengaturan |
| `mobile/` | Flutter & Dart (Android, iOS, Tablet, Web) | - | Aplikasi belanja pelanggan (dapat berjalan offline/mock maupun terhubung ke API backend) |
| `docs/` | Markdown | - | Dokumentasi arsitektur, design system, dan laporan pengujian per fase |

---

## 2. Prasyarat (Prerequisites)

Pastikan perangkat Anda sudah terpasang:
1. **Node.js & npm** (untuk `backend/` dan `admin/`)
2. **Flutter SDK** dengan Dart SDK `^3.14.0` (untuk `mobile/`)
3. **Docker Desktop** atau **PostgreSQL 16** lokal *(opsional — bisa dilewati jika memakai mode database in-memory `dev:mem`)*
4. **Target Flutter**: Google Chrome (Web), Android Emulator/Device, atau iOS Simulator/Device

---

## 3. Cara Menjalankan Aplikasi

### Langkah 1 — Menjalankan Backend (`backend/`)

Anda dapat memilih **Opsi A (In-Memory Database)** untuk mencoba cepat tanpa instalasi database, atau **Opsi B (PostgreSQL)** agar data tersimpan permanen.

#### Opsi A: Mode Cepat Tanpa PostgreSQL (In-Memory DB)
Cocok untuk preview/pengujian lokal. Data awal otomatis terisi, namun akan reset saat server dimatikan.
```powershell
cd backend
npm install
npm run dev:mem
```

#### Opsi B: Mode PostgreSQL (Docker Compose — Data Persisten)
1. Pastikan Docker sudah berjalan, lalu masuk ke folder `backend`:
   ```powershell
   cd backend
   copy .env.example .env
   docker compose up -d
   npm install
   npm run dev
   ```
2. Server otomatis menjalankan migrasi SQL (`migrations/001_initial_schema.sql`) dan mengisi data awal (*seed*) saat `NODE_ENV` bukan `production`.
3. Jika ingin menjalankan migrasi atau seeding secara manual:
   ```powershell
   npm run migrate
   npm run seed
   ```

#### Verifikasi Backend
- Buka `http://localhost:4000/health` di browser. Jika berhasil, respons JSON menampilkan `"status": "ok"`.
- Untuk menjalankan pengujian dan typecheck backend:
  ```powershell
  npm run typecheck
  npm test
  ```

---

### Langkah 2 — Menjalankan Web Admin Dashboard (`admin/`)

Buka terminal baru:
```powershell
cd admin
copy .env.example .env
npm install
npm run dev
```
- Akses dashboard di browser melalui **`http://localhost:3000`**.
- Secara default `admin/.env.example` mengarah ke `VITE_API_BASE_URL=http://localhost:4000`.
- Perintah tambahan untuk verifikasi build:
  ```powershell
  npm run typecheck
  npm run build
  ```

---

### Langkah 3 — Menjalankan Aplikasi Mobile (`mobile/`)

Buka terminal baru:
```powershell
cd mobile
flutter pub get
```

Pilih cara menjalankan sesuai kebutuhan:

1. **Mode Terhubung ke Backend (Web Chrome)**:
   ```powershell
   flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:4000
   ```
   > **Catatan CORS**: Jika backend dijalankan menggunakan file `.env` hasil salinan dari `.env.example`, nilai `CORS_ORIGIN` default adalah `http://localhost:3000,http://127.0.0.1:18080`. Agar Flutter Web tidak terkena blokir CORS, jalankan pada port `18080`:
   > ```powershell
   > flutter run -d chrome --web-hostname=127.0.0.1 --web-port=18080 --dart-define=API_BASE_URL=http://localhost:4000
   > ```
   > Atau tambahkan URL port Chrome Anda ke `CORS_ORIGIN` di `backend/.env`.

2. **Mode Terhubung ke Backend (Android Emulator)**:
   Gunakan `10.0.2.2` sebagai alamat host mesin lokal dari dalam emulator Android:
   ```powershell
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000
   ```

3. **Mode Standalone / Mock Lokal (Tanpa Backend)**:
   Jika dijalankan tanpa `--dart-define=API_BASE_URL=...`, aplikasi tetap berjalan menggunakan data katalog lokal, `SharedPreferences`, dan simulasi checkout Mock QRIS:
   ```powershell
   flutter run -d chrome
   # atau
   flutter run
   ```

4. **Menjalankan Pengujian Flutter**:
   ```powershell
   flutter test
   ```

---

## 4. Akun Demo & Kode Voucher Default

Data berikut otomatis dibuat oleh `backend/src/db/seedData.ts` (mode development):

### Akun Login
| Peran | Email | Password Default | Keterangan |
| :--- | :--- | :--- | :--- |
| **Admin (`super_admin`)** | `admin@rianawangi.id` | `RianaAdmin123!` | Login ke Web Admin Dashboard (`http://localhost:3000`) |
| **Pelanggan Demo** | `nadia.putri@rianawangi.id` | `RianaDemo123!` | Tier `Silver Member` (`RW-2026-0418`), `1.250` poin, alamat Jakarta Selatan |

*(Password seed dapat diganti via environment variable `SEED_ADMIN_PASSWORD` dan `SEED_DEMO_PASSWORD` di `backend/.env`.)*

### Kode Voucher yang Tersedia
- **Backend API (`seedData.ts`)**:
  - `WANGI15` — Diskon 15% (maksimal Rp 100.000, minimum subtotal Rp 100.000)
  - `MEMBER20K` — Potongan Rp 20.000 (minimum subtotal Rp 150.000)
- **Mode Offline/Lokal Mobile (`app_state.dart`)**:
  - `WANGI15` — Diskon 15%
  - `HEMAT25K` — Potongan Rp 25.000 (minimum subtotal Rp 150.000)

---

## 5. Tutorial Cara Menggunakan Aplikasi

### A. Aplikasi Pelanggan (`mobile/`)

1. **Splash, Onboarding & Masuk Akun**
   - Saat pertama dibuka, aplikasi menampilkan Splash Screen dan Onboarding singkat.
   - Pada layar **Sign In / Register**, Anda bisa langsung menekan tombol masuk dengan akun demo yang sudah terisi (`nadia.putri@rianawangi.id`), mendaftar akun baru, atau memilih **Lanjut sebagai Tamu (Guest)**.

2. **Menjelajah & Mencari Produk (`Home` & `Shop`)**
   - Di tab **Home**, lihat banner promo, produk populer, best seller, dan rekomendasi.
   - Di tab **Shop / Categories**, gunakan kolom pencarian, filter kategori (*Parfum Signature*, *Reed Diffuser*, *Body Mist & Care*, *Lilin Aromaterapi*, *Essential Oil*, *Paket Hadiah*), filter rentang harga, serta pengurutan (*Populer*, *Harga Terendah/Tertinggi*, *Rating*).
   - Ketuk ikon hati untuk menambahkan produk ke **Wishlist**.

3. **Detail Produk, Varian & Ulasan**
   - Buka produk untuk melihat galeri gambar, deskripsi aroma, dan memilih **varian** (misalnya `30 ml`, `50 ml`, `100 ml`).
   - Atur jumlah lalu tekan **Tambah ke Keranjang**.
   - Di bagian **Ulasan Produk**, Anda bisa memfilter ulasan yang memiliki foto/video. Jika Anda sudah pernah membeli produk tersebut (akun demo sudah memiliki riwayat pembelian `rw-edp-01` dan `rw-dif-01`), Anda dapat menulis ulasan serta melampirkan foto atau video berdurasi maksimal **10 detik**.

4. **Keranjang Belanja, Voucher & Poin (`Cart`)**
   - Buka ikon keranjang di pojok kanan atas.
   - Centang item yang ingin dibayar, ubah jumlah dengan stepper, masukkan kode voucher (mis. `WANGI15`), dan aktifkan toggle **Gunakan Poin Reward** jika ingin memotong total belanja dengan poin.

5. **Checkout & Pembayaran QRIS (`CheckoutPreviewScreen` & `QrisPaymentScreen`)**
   - Periksa atau ganti alamat pengiriman melalui tombol **Ubah** (halaman **Alamat Pengiriman** mendukung tambah, edit, hapus, dan atur alamat utama).
   - Pilih layanan kurir: **GoSend Instant** atau **GrabExpress**.
   - Tekan tombol buat pesanan untuk menuju layar **Pembayaran QRIS** yang menampilkan nominal IDR, QR code dinamis, dan timer hitung mundur 15 menit.
   - Jika kredensial payment gateway produksi belum diisi, sistem akan menampilkan banner **Mode Development (Mock QRIS)** sebagai simulasi aman.

6. **Pesanan, Rewards & Pengaturan Akun**
   - **Tab Orders**: Pantau status pesanan dan proses pengiriman.
   - **Tab Rewards**: Lihat kartu membership (Regular, Silver, Gold, Platinum), progres poin, dan keuntungan tiap tier.
   - **Tab Account**: Kelola buku alamat, pengaturan notifikasi, dan ganti bahasa **Indonesia (`ID`) / English (`EN`)** secara real-time.

---

### B. Web Admin Dashboard (`admin/`)

1. **Login Admin**
   - Buka `http://localhost:3000`.
   - Masukkan email `admin@rianawangi.id` dan password `RianaAdmin123!`.
   - Anda dapat mengganti bahasa antarmuka (`ID` / `EN`) dari tombol toggle bahasa di panel navigasi.

2. **Navigasi Modul Dashboard**
   - **Overview**: Ringkasan total penjualan, total transaksi, jumlah pelanggan, total poin ditukar, daftar produk terlaris, serta distribusi tier membership.
   - **Produk (`Products`)**: Cari produk, buat produk baru (beserta kategori, gambar, dan varian), serta sesuaikan stok varian langsung dengan tombol cepat (`+5` / `-1`).
   - **Ulasan (`Reviews`)**: Pantau dan moderasi ulasan serta media foto/video yang dikirim pelanggan.
   - **Pesanan & Pengiriman (`Orders`)**: Filter daftar pesanan berdasarkan status, ubah status pesanan secara inline, dan lakukan **Dispatch Kurir** (`GoSend` / `GrabExpress`). Terdapat indikator jelas apakah pengiriman berjalan dalam `Development Mock` atau `Live API`.
   - **Pelanggan & Membership (`Customers`)**: Lihat direktori pelanggan (kode member, tier, saldo poin, total belanja) dan ubah aturan ambang batas/diskon tiap **Membership Tier** *(khusus role `admin`)*.
   - **Promosi & Voucher (`Promotions`)**: Buat kode voucher baru dan aktifkan/nonaktifkan voucher yang berjalan.
   - **Pengaturan & Audit Log (`Settings`)**: Ubah aturan perhitungan poin loyalitas (rasio poin per rupiah, nilai tukar poin, batas maksimal diskon poin, masa kedaluwarsa) dan periksa catatan **Security Audit Logs** *(khusus role `admin`)*.

---

## 6. Catatan Mode Development & Troubleshooting

- **Payment & Kurir Mock Mode**: Selama variabel `QRIS_GATEWAY_BASE_URL`, `GOSEND_*`, dan `GRABEXPRESS_*` di `backend/.env` dikosongkan (`QRIS_GATEWAY_PROVIDER=mock`), seluruh transaksi QRIS dan dispatch kurir berjalan dalam **Mode Development Mock** sehingga aman diuji tanpa biaya atau akun mitra produksi.
- **Port Bentrok**: Pastikan port `4000` (Backend), `3000` (Admin), dan `5432` (PostgreSQL jika memakai Docker) tidak sedang dipakai oleh aplikasi lain.
- **Admin Dashboard Gagal Memuat Data**: Pastikan backend sudah menyala di `http://localhost:4000` dan `admin/.env` memiliki `VITE_API_BASE_URL=http://localhost:4000`.

---

## 7. Build & Install Aplikasi di Android (APK)

Konfigurasi Android sudah disiapkan pada `mobile/android/app/build.gradle.kts` (`applicationId = "com.rianawangi.riana_wangi"`) dan `mobile/android/app/src/main/AndroidManifest.xml` (`android:label="RIANA WANGI"`, izin `INTERNET`, dan `usesCleartextTraffic="true"` untuk pengujian API lokal).

### A. Persiapan Tools di Windows (Sekali Saja)
Untuk mengompilasi file `.apk`, komputer harus memiliki **JDK 17** dan **Android SDK**:
1. Install **Android Studio** (termasuk **Android SDK**, **Android SDK Platform-Tools**, dan **Android SDK Command-line Tools**) dari https://developer.android.com/studio.
2. Setelah Android Studio terpasang, buka **SDK Manager** → pastikan **Android SDK Platform** (mis. API 34/35) dan **Android SDK Build-Tools** tercentang, lalu jalankan di terminal:
   ```powershell
   flutter doctor --android-licenses
   flutter doctor
   ```
   Pastikan bagian `[√] Android toolchain` sudah bertanda centang hijau.

### B. Build File APK untuk Diinstall di HP Android
Masuk ke folder `mobile/`:
```powershell
cd f:\riana-wangi\mobile
flutter pub get
```
Pilih salah satu mode build APK:
- **APK Standalone (Bisa dipakai langsung di HP tanpa server backend)**:
  ```powershell
  flutter build apk --release
  ```
- **APK Terhubung ke Backend Lokal via Wi-Fi yang Sama** (ganti `<IP-LAPTOP>` dengan IPv4 komputer Anda, cek lewat `ipconfig`):
  ```powershell
  flutter build apk --release --dart-define=API_BASE_URL=http://<IP-LAPTOP>:4000
  ```

Hasil file APK berada di:
`mobile\build\app\outputs\flutter-apk\app-release.apk`

### C. Cara Install ke HP Android
1. **Langsung via File APK**: Salin `app-release.apk` ke HP Android, buka file tersebut di File Manager HP, izinkan *"Install from Unknown Sources"*, lalu ketuk **Install**.
2. **Langsung via Kabel USB (USB Debugging aktif)**:
   ```powershell
   flutter devices
   flutter install
   ```

