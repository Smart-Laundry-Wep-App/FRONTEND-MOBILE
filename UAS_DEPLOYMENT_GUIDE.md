# SCA Smart Laundry — Simple UAS Deployment Guide

Panduan ringkas deployment proyek akademik **SCA Smart Laundry** untuk demonstrasi UAS menggunakan layanan gratis/berbiaya rendah dan mudah dipelihara.

## Arsitektur Hosting Sederhana
1. **Database (MySQL 8 Cloud):** Aiven for MySQL (Free Tier) / Filess.io / Railway MySQL
2. **Backend API (Node.js + Express):** Render Web Service (Free Tier via `render.yaml`) atau Railway
3. **Web Admin Dashboard (Next.js 16.5.0):** Vercel (`*.vercel.app` default domain)
4. **Payment Gateway:** Midtrans **Sandbox** (`MIDTRANS_IS_PRODUCTION=false`)
5. **Mobile App (Flutter Android):** Release APK (`--dart-define=API_BASE_URL=https://<backend-url>/api`)

---

## 1. Setup Database MySQL 8 Cloud
1. Buat instance **MySQL 8** gratis (contoh: **Aiven Console** -> Create Service -> MySQL Free Plan, atau **Filess.io**).
2. Salin connection string `DATABASE_URL` (`mysql://user:password@host:port/defaultdb?ssl-mode=REQUIRED`) atau catat `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`.
3. Import schema & data awal dari folder `BACKEND`:
   - Otomatis saat Backend pertama kali dijalankan (`npm run migrate && npm start` sudah dikonfigurasi pada `render.yaml`), **ATAU** jalankan manual dari laptop dengan `DATABASE_URL` menunjuk ke MySQL Cloud:
     ```powershell
     $env:DATABASE_URL="mysql://USER:PASS@HOST:PORT/DB_NAME?ssl-mode=REQUIRED"
     npm --prefix "D:\Semester 3 TI\Pemrograman Web Framework\FULLSTACK WEB-LAUNDRY\BACKEND" run migrate
     ```
   - `migrate.js` menjalankan [001_initial_schema.sql](file:///D:/Semester%203%20TI/Pemrograman%20Web%20Framework/FULLSTACK%20WEB-LAUNDRY/BACKEND/database/migrations/001_initial_schema.sql) dan memigrasi data `db.json` ke MySQL Cloud secara transaksional tanpa menimpa data yang sudah ada.

---

## 2. Setup Backend Express (Render Free Tier)
1. Seluruh perubahan terbaru Backend sudah ter-push di repo `Smart-Laundry-Wep-App/BACKEND-WEBSITE-V1-OLD` pada branch **`integration/mobile-web-sync`**.
2. Buka [Render Dashboard](https://dashboard.render.com) -> **New +** -> **Web Service** -> pilih repo `Smart-Laundry-Wep-App/BACKEND-WEBSITE-V1-OLD` (branch **`integration/mobile-web-sync`**).
3. Pengaturan Build & Start (otomatis terbaca dari `BACKEND/render.yaml`):
   - **Runtime:** `Node`
   - **Build Command:** `npm install`
   - **Start Command:** `npm run migrate && npm start`
   - **Health Check Path:** `/api/health`
4. Isi Environment Variables pada Render (lihat Bagian 5 di bawah).
5. Verifikasi setelah deploy: buka `https://<nama-service>.onrender.com/api/health` -> pastikan merespons HTTP `200` dan `"database": "mysql_connected"`.

---

## 3. Setup Web Admin Next.js (Vercel)
1. Perubahan terbaru Web Admin sudah ter-push di repo `Smart-Laundry-Wep-App/FRONTEND-WEBSITE` pada branch **`integration/mobile-web-sync`**.
2. Login ke Vercel (`vercel login` atau via [Vercel Dashboard](https://vercel.com/new)), import repo `Smart-Laundry-Wep-App/FRONTEND-WEBSITE` dan pilih Production/Deploy branch **`integration/mobile-web-sync`**.
3. Framework preset: **Next.js** (Build Command: `npm run build`, Output Directory: `.next`).
4. Set Environment Variables pada **Vercel Project Settings -> Environment Variables**:
   - `BACKEND_INTERNAL_URL` = `https://<nama-service>.onrender.com` *(tanpa `/api`)*
   - `NEXT_PUBLIC_API_URL` = `https://<nama-service>.onrender.com/api`
5. Deploy! Gunakan domain default `https://<project>.vercel.app`.
6. Kembali ke Render dan pastikan `CORS_ORIGIN` & `MIDTRANS_FINISH_URL` sudah diisi dengan URL `.vercel.app` tersebut.

---

## 4. Build Flutter Android Release APK (Non-Localhost)
Jalankan dari `d:\FRONTEND-MOBILE-main` dengan mengganti URL sesuai backend yang sudah live:

```powershell
flutter build apk --release --no-pub --dart-define=API_BASE_URL=https://<nama-service>.onrender.com/api
```

- Output APK siap demo UAS: `d:\FRONTEND-MOBILE-main\build\app\outputs\flutter-apk\app-release.apk`.
- Build release menggunakan keystore `android/key.properties` dan memblokir fallback `localhost` / `10.0.2.2` secara otomatis (`kReleaseMode` guard pada `lib/services/api_config.dart`).
- Bagikan/install file `.apk` langsung ke HP Android untuk demo UAS (jangan upload ke Google Play Store).

---

## 5. Template Environment Variables (Nama Variabel Saja)

### A. Backend API (`BACKEND/.env.example`)
- `NODE_ENV` = `production`
- `PORT` *(diisi otomatis oleh Render/hosting)*
- `DATABASE_URL` *(atau `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`)*
- `DB_SSL` = `true`
- `JWT_SECRET` *(string acak minimal 32 karakter, atau auto-generate di Render)*
- `JWT_EXPIRES_IN` = `7d`
- `CORS_ORIGIN` = `https://<project>.vercel.app`
- `MIDTRANS_IS_PRODUCTION` = `false` *(Wajib Sandbox untuk UAS)*
- `MIDTRANS_SERVER_KEY` *(Server Key Midtrans Sandbox)*
- `MIDTRANS_CLIENT_KEY` *(Client Key Midtrans Sandbox)*
- `MIDTRANS_FINISH_URL` = `https://<project>.vercel.app/payment/finish`

### B. Web Admin (`FRONTEND-WEBSITE-main/.env.example`)
- `BACKEND_INTERNAL_URL` = `https://<nama-service>.onrender.com`
- `NEXT_PUBLIC_API_URL` = `https://<nama-service>.onrender.com/api`

### C. Flutter Mobile (Build Flag)
- `API_BASE_URL` = `https://<nama-service>.onrender.com/api` *(dikirim via `--dart-define=API_BASE_URL=...`)*

---

## 6. Cara Update & Redeploy Setelah Perubahan Kode
1. **Update Web Admin / Backend:** Edit kode -> `git commit` -> `git push origin HEAD:integration/mobile-web-sync`.
   - **Vercel** & **Render** otomatis rebuild dan redeploy dari branch `integration/mobile-web-sync`.
2. **Update Mobile App:** Edit kode Flutter -> jalankan kembali:
   ```powershell
   flutter build apk --release --no-pub --dart-define=API_BASE_URL=https://<nama-service>.onrender.com/api
   ```
   Lalu install ulang APK hasil build terbaru ke perangkat Android demo.

---

## 7. Checklist Verifikasi UAS (10 Skenario Wajib)
Setelah URL cloud live terhubung, uji urutan skenario berikut secara end-to-end:
1. Pelanggan login dari APK Android (`POST /api/auth/login`).
2. Admin login dari URL Vercel (`POST /api/auth/login` via `HttpOnly` cookie).
3. Pelanggan membuat pesanan laundry (`POST /api/orders`).
4. Admin melihat pesanan masuk & mengubah berat (`PUT /api/orders/:id`).
5. Admin memperbarui status (`PATCH /api/orders/:id/status`) dan mobile melihat status terbaru.
6. Fitur lacak driver/status (`GET /api/tracking/:orderCode`) tampil sesuai pesanan milik user.
7. Pelanggan melakukan pembayaran via **Midtrans Sandbox** (`POST /api/payments/charge` + webhook/status check).
8. Riwayat pesanan tampil konsisten di Mobile & Web Admin.
9. Restart backend / refresh halaman dan pastikan data tetap tersimpan di **MySQL Cloud** (bukan file JSON).
10. Baik Web Admin maupun APK Android berjalan normal ke Backend URL cloud tanpa error CORS/localhost.
