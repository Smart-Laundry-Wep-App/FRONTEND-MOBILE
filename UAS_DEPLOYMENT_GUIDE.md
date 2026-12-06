# SCA Smart Laundry — Simple UAS Deployment Guide

Panduan ringkas deployment proyek akademik **SCA Smart Laundry** untuk demonstrasi UAS menggunakan layanan gratis/berbiaya rendah dan mudah dipelihara.

## Arsitektur Hosting Live (Aktif untuk UAS)
1. **Database (MySQL 8 Cloud):** **Railway MySQL 8** (project `sca-smart-laundry-uas`, service `MySQL`, internal `MYSQL_URL`)
2. **Backend API (Node.js + Express):** **Railway** — `https://sca-laundry-api-production.up.railway.app`
3. **Web Admin Dashboard (Next.js 16.5.0):** **Vercel** — `https://sca-smart-laundry-uas-rendra.vercel.app`
4. **Payment Gateway:** Midtrans **Sandbox** (`MIDTRANS_IS_PRODUCTION=false`)
5. **Mobile App (Flutter Android):** Release APK (`--dart-define=API_BASE_URL=https://sca-laundry-api-production.up.railway.app/api`)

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

## 2. Setup Backend Express (Railway)
1. Seluruh perubahan terbaru Backend sudah ter-push di repo `Smart-Laundry-Wep-App/BACKEND-WEBSITE-V1-OLD` pada branch **`integration/mobile-web-sync`**.
2. Konfigurasi build & start otomatis terbaca dari `BACKEND/railway.json` (`npm run migrate && npm start`, healthcheck `/api/health`).
3. Layanan live aktif di **`https://sca-laundry-api-production.up.railway.app`** dan terhubung ke Railway MySQL 8 melalui `${{MySQL.MYSQL_URL}}`.
4. Verifikasi health check: buka `https://sca-laundry-api-production.up.railway.app/api/health` -> merespons HTTP `200` dengan `"database": "mysql_connected"`.

---

## 3. Setup Web Admin Next.js (Vercel)
1. Perubahan terbaru Web Admin sudah ter-push di repo `Smart-Laundry-Wep-App/FRONTEND-WEBSITE` pada branch **`integration/mobile-web-sync`**.
2. Project Vercel (`sca-smart-laundry-uas-rendra`) aktif di **`https://sca-smart-laundry-uas-rendra.vercel.app`**.
3. Environment Variables pada Vercel (Production):
   - `BACKEND_INTERNAL_URL` = `https://sca-laundry-api-production.up.railway.app` *(tanpa `/api`)*
   - `NEXT_PUBLIC_API_URL` = `https://sca-laundry-api-production.up.railway.app/api`
4. Pada Railway `sca-laundry-api`, `CORS_ORIGIN` dan `MIDTRANS_FINISH_URL` diarahkan ke URL Vercel tersebut.

---

## 4. Build Flutter Android Release APK (Non-Localhost)
Jalankan dari `d:\FRONTEND-MOBILE-main`:

```powershell
flutter build apk --release --no-pub --dart-define=API_BASE_URL=https://sca-laundry-api-production.up.railway.app/api
```

- Output APK siap demo UAS: `d:\FRONTEND-MOBILE-main\build\app\outputs\flutter-apk\app-release.apk`.
- Build release menggunakan keystore `android/key.properties` dan memblokir fallback `localhost` / `10.0.2.2` secara otomatis (`kReleaseMode` guard pada `lib/services/api_config.dart`).
- Bagikan/install file `.apk` langsung ke HP Android untuk demo UAS (jangan upload ke Google Play Store).

---

## 5. Template Environment Variables (Nama Variabel Saja)

### A. Backend API (`BACKEND/.env.example`)
- `NODE_ENV` = `production`
- `HOST` = `0.0.0.0`
- `PORT` *(diisi otomatis oleh Railway)*
- `MYSQL_URL` / `DATABASE_URL` *(linked ke Railway MySQL 8: `${{MySQL.MYSQL_URL}}`)*
- `DB_SSL` = `false` *(jaringan privat internal Railway)*
- `JWT_SECRET` *(string acak minimal 32 karakter)*
- `JWT_EXPIRES_IN` = `7d`
- `CORS_ORIGIN` = `https://sca-smart-laundry-uas-rendra.vercel.app`
- `MIDTRANS_IS_PRODUCTION` = `false` *(Wajib Sandbox untuk UAS)*
- `MIDTRANS_SERVER_KEY` *(Server Key Midtrans Sandbox)*
- `MIDTRANS_CLIENT_KEY` *(Opsional jika Snap redirect URL digunakan)*
- `MIDTRANS_FINISH_URL` = `https://sca-smart-laundry-uas-rendra.vercel.app/payment/finish`

### B. Web Admin (`FRONTEND-WEBSITE-main/.env.example`)
- `BACKEND_INTERNAL_URL` = `https://sca-laundry-api-production.up.railway.app`
- `NEXT_PUBLIC_API_URL` = `https://sca-laundry-api-production.up.railway.app/api`

### C. Flutter Mobile (Build Flag)
- `API_BASE_URL` = `https://sca-laundry-api-production.up.railway.app/api` *(default release di `lib/services/api_config.dart` & flag `--dart-define=API_BASE_URL=...`)*

---

## 6. Cara Update & Redeploy Setelah Perubahan Kode
1. **Update Web Admin:** Edit kode -> `git commit` -> `git push origin HEAD:integration/mobile-web-sync` lalu jalankan `vercel --prod` (atau redeploy dari Vercel Dashboard).
2. **Update Backend:** Edit kode -> `git commit` -> `git push origin HEAD:integration/mobile-web-sync` lalu jalankan `npx @railway/cli up --service sca-laundry-api --detach` dari folder `BACKEND`.
3. **Update Mobile App:** Edit kode Flutter -> jalankan kembali:
   ```powershell
   flutter build apk --release --no-pub --dart-define=API_BASE_URL=https://sca-laundry-api-production.up.railway.app/api
   ```
   Lalu install ulang APK hasil build terbaru ke perangkat Android demo.

---

## 7. Checklist Verifikasi UAS (10 Skenario Wajib)
Setelah URL cloud live terhubung, urutan skenario berikut telah diverifikasi end-to-end (`11/11` check PASS pada deployment Vercel + Railway + Railway MySQL 8 + Midtrans Sandbox):
1. Pelanggan login dari Backend API / APK Android (`POST /api/auth/login` -> Bearer JWT).
2. Admin login dari URL Vercel (`https://sca-smart-laundry-uas-rendra.vercel.app/api/auth/login` -> `HttpOnly` cookie `sca_session`).
3. Pelanggan membuat pesanan laundry (`POST /api/orders`).
4. Admin melihat pesanan masuk & mengubah berat (`PUT /api/orders/:id`).
5. Admin memperbarui status (`PATCH /api/orders/:id/status`) dan mobile melihat status terbaru (`GET /api/orders/:id`).
6. Fitur lacak driver/status (`GET /api/tracking/:orderCode`) tampil sesuai pesanan milik user.
7. Pelanggan melakukan pembayaran via **Midtrans Sandbox** (`POST /api/payments/charge` mengembalikan URL checkout `app.sandbox.midtrans.com` + `GET /api/payments/status/:orderId`).
8. Riwayat pesanan tampil konsisten di Mobile & Web Admin.
9. Data tersimpan permanen pada **Railway MySQL 8** (`/api/health` -> `"database": "mysql_connected"`).
10. Baik Web Admin (`sca-smart-laundry-uas-rendra.vercel.app`) maupun APK Android (`app-release.apk`) mengarah ke `https://sca-laundry-api-production.up.railway.app/api` tanpa fallback `localhost`.
