# SCA Smart Laundry — Full System Audit & Production Readiness Report

**Report Updated:** 2026-12-06 (Post-Remediation & Release Build Verification)  
**System Scope:** SCA Smart Laundry (Customer Mobile App, Admin Web Platform, Backend REST API, MySQL 8 Database Layer)  
**Assessment Verdict:** **STAGING-READY / CODE-COMPLETE — EXTERNAL INFRASTRUCTURE & CREDENTIALS REQUIRED BEFORE PUBLIC LAUNCH**  
*(All code-level Critical and High issues—MySQL 8 relational migration, `HttpOnly` cookie auth + CSRF + token revocation, `0` npm audit vulnerabilities on both Backend and Web Admin, Next.js `16.5.0` production build, complete Web Admin CRUD/export/filter/password flows, and signed Android Release `APK`/`AAB` with `com.scasmartlaundry.app`—have been implemented and verified. Remaining blockers are strictly external: cloud hosting/TLS provisioning, production secrets & Midtrans live merchant keys, SMTP email service for password reset, and iOS Xcode archive build.)*

---

## 1. Project Overview

### 1.1 Active Architecture & Repositories

| Layer | Technology Stack | Root Path | Current State |
| :--- | :--- | :--- | :--- |
| **User Platform (Mobile)** | Flutter (Dart SDK `^3.13.1`), Material 3, `http`, `shared_preferences`, `flutter_map`, `latlong2`, `geolocator`, `image_picker`, `url_launcher`, `webview_flutter` | `d:\FRONTEND-MOBILE-main` | Signed Android `APK` (`56.3 MB`) & `AAB` (`54.5 MB`) + Web release built; `applicationId = com.scasmartlaundry.app` |
| **Admin Platform (Web)** | Next.js `16.5.0` (Turbopack), React `19`, TypeScript `5.9.3`, Lucide Icons | `D:\Semester 3 TI\Pemrograman Web Framework\FULLSTACK WEB-LAUNDRY\FRONTEND-WEBSITE-main\FRONTEND-WEBSITE-main` | `0` CVEs, `HttpOnly` same-origin proxy + `middleware.ts` + full CRUD handlers; `next build` verified |
| **Backend API** | Node.js ESM, Express `^4.21.2`, `mysql2`, `cookie-parser`, `bcryptjs`, `jsonwebtoken`, `cors`, `dotenv`, `morgan` | `D:\Semester 3 TI\Pemrograman Web Framework\FULLSTACK WEB-LAUNDRY\BACKEND` | Migrated to MySQL 8 + `0` `npm audit` CVEs + `10/10` API/Concurrency/E2E tests passing |
| **Database** | MySQL `8.0.30` InnoDB UTF8MB4 (`sca_smart_laundry_v2`, configurable via `DB_NAME`) | `BACKEND/database/migrations/001_initial_schema.sql` | Active runtime (`db.json` preserved untouched as migration source) |

### 1.2 Component & Data-Flow Overview

```mermaid
flowchart LR
    Mobile["Customer Mobile App<br/>(Flutter / com.scasmartlaundry.app)"] -->|HTTPS/JSON + Bearer JWT| API["Backend REST API<br/>(Express :5000 /api/*)"]
    WebAdmin["Admin Web Dashboard<br/>(Next.js 16.5.0 :3000 + middleware.ts)"] -->|Same-Origin /api/* Rewrite + HttpOnly Cookie + CSRF Header| API
    API -->|mysql2/promise Pool + ACID Transactions| MySQL[("MySQL 8.0 InnoDB<br/>(13 Normalized Tables)")]
    API -->|Snap API Charge & Webhook| Midtrans["Midtrans Payment Gateway"]
    API -->|Token Verification| OAuth["Google OAuth2 / Meta Graph API"]
```

---

## 2. Audit Findings & Remediation Status

| # | Original Problem | Root Cause | Solution Implemented | Files Modified / Added | Current Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **1** | Flat-file JSON DB (`db.json`) | `src/models/db.js` stored all entities in one JSON file without transactions, locks, or FK constraints | Migrated all 9 collections into MySQL `8.0.30` (`sca_smart_laundry_v2`, 13 InnoDB tables) with `mysql2/promise` pool, ACID `withTransaction`, atomic `id_sequences`, `audit_logs`, `revoked_tokens`, `migrate.js`, `backup.js`, `restore.js`; `db.json` preserved untouched | `BACKEND/database/migrations/001_initial_schema.sql`, `src/models/db.js`, `src/config/env.js`, `src/scripts/migrate.js`, `backup.js`, `restore.js`, `seed.js`, `src/server.js`, all 12 controllers | **READY** |
| **2** | Backend `body-parser` High CVE (CVSS 7.5) | Express transitive dependency `<1.20.9` | Ran `npm audit fix`; verified `npm audit --json` returns `0` vulnerabilities | `BACKEND/package-lock.json`, `package.json` | **READY** |
| **3** | Web Admin JWT in `localStorage` & client-only guard | `lib/api.ts` stored `sca_auth_token` in `localStorage`; no Next.js SSR redirect; hardcoded admin password in `login/page.tsx` | Added same-origin `/api/*` rewrite (`next.config.mjs`), server-side `middleware.ts`, `HttpOnly; SameSite=Lax` cookies (`sca_session`), `X-Requested-With` CSRF & Origin validation, DB-backed JWT `jti` revocation on `logout`, and cleared hardcoded login credentials | `WEB/next.config.mjs`, `middleware.ts`, `lib/api.ts`, `components/AuthGuard.tsx`, `app/login/page.tsx`, `app/(admin)/logout/page.tsx`, `BACKEND/src/middlewares/auth.middleware.js`, `src/utils/jwt.js`, `src/controllers/auth.controller.js` | **READY** |
| **4** | Web Admin 9 npm audit CVEs (`next`, `cross-spawn`) | `next` on `^16.4.2` & `typescript@7.0.2` conflicted with `eslint-config-next@16.5.0` | Set `typescript@5.9.3`, upgraded `next` & `eslint-config-next` to `16.5.0`, ran `npm audit fix`; verified `0` vulnerabilities & clean `next build` | `WEB/package.json`, `package-lock.json`, `next-env.d.ts` | **READY** |
| **5** | Web Admin incomplete CRUD/export/filter handlers | `layanan-harga`, `info-promo`, `pembayaran`, `kelola-pesanan`, `profil-admin` lacked create/edit/delete/export/filter/password handlers | Implemented Service & Promo create/edit/toggle/delete modals + CSV exports, Payment row selection Delete + `PaymentCalendar` date-range filtering, Order Delete (with Lunas ledger guard `409`), and Admin Change Password form | `app/(admin)/layanan-harga/page.tsx`, `info-promo/page.tsx`, `pembayaran/page.tsx`, `kelola-pesanan/page.tsx`, `profil-admin/page.tsx` | **READY** |
| **6** | Critical API Security Bypasses (OAuth, Tracking IDOR, Mock Checkout, Auth Rate Limit, Input Bounds) | Unverified OAuth emails/tokens, `optionalAuth` tracking, unguarded mock checkout in prod, missing rate limiting, raw `req.body` mass assignment | Server-side Google/Facebook token verification + Admin social-login block; `authenticate` + ownership check (`403`/`404`) on tracking; `403` prod guard on mock checkout; auth rate limiter (`30/15m`); field whitelists & numeric bounds | `auth.controller.js`, `tracking.routes.js`, `tracking.controller.js`, `payment.controller.js`, `service.controller.js`, `promo.controller.js`, `order.controller.js`, `rateLimit.middleware.js`, `app.js`, `env.js` | **READY** |
| **7** | Mobile Release Config, Signing & Auth Bypass | `ScreenPreviewShell` bypassed login; Android `com.example...` ID & debug release signing; cleartext HTTP allowed; iOS camera/gallery keys missing; legacy `/oauth/*` secret inputs | Auth-gated default boot (`DashboardScreen` / `LoginScreen`); set `applicationId = "com.scasmartlaundry.app"`; generated gitignored PKCS12 release keystore + `key.properties` + `proguard-rules.pro` (`kotlin.incremental=false`); added `network_security_config.xml` HTTPS enforcement + `https` `<queries>`; updated `ios/Runner/Info.plist`; removed `/oauth/*` client secret UI | `MOBILE/lib/main.dart`, `android/app/build.gradle.kts`, `android/gradle.properties`, `proguard-rules.pro`, `AndroidManifest.xml`, `network_security_config.xml`, `key.properties.example`, `.gitignore`, `ios/Runner/Info.plist`, `lib/services/auth_service.dart`, `lib/widgets/social_auth_dialog.dart` | **READY** |
| **8** | Signed Android APK & AAB Release Builds | Required verified non-debug release artifacts pointing to HTTPS API | Built signed `app-release.apk` (`56.3 MB`) and `app-release.aab` (`54.5 MB`); verified v2 signature (`CN=SCA Smart Laundry`, RSA 2048) via `apksigner verify` | `build/app/outputs/flutter-apk/app-release.apk`, `build/app/outputs/bundle/release/app-release.aab` | **READY** |
| **9** | Staging Deployment Infrastructure | Missing containerization, reverse proxy TLS config, and backup/restore runbook | Added `Dockerfile` for Backend & Web Admin, `docker-compose.staging.yml`, `nginx.staging.conf`, `.env.*.staging.example`, and `STAGING_RUNBOOK.md` | `BACKEND/Dockerfile`, `WEB/Dockerfile`, `BACKEND/deploy/*`, `FULLSTACK WEB-LAUNDRY/deploy/*` | **READY (Templates)** |

---

## 3. Issue Priority Summary

- **CRITICAL Resolved:** JSON DB -> MySQL 8 migration (`C-1`), OAuth bypass (`C-2`), Tracking IDOR (`C-3`), Mock Payment prod bypass (`C-4`), Android `com.scasmartlaundry.app` ID + PKCS12 release signing + APK/AAB verification (`C-5`), Next.js `16.5.0` upgrade & `0` Web Admin CVEs (`C-6`), Mobile preview auth bypass (`C-7`).
- **HIGH Resolved:** `HttpOnly` cookie auth + SSR `middleware.ts` + CSRF (`H-1`), JWT `jti` revocation on logout (`H-2`), Production `JWT_SECRET` guard (`H-3`), Auth rate limiting (`H-4`), Backend `body-parser` `0` CVEs (`H-5`), Web Admin CRUD/export/filter/password completion (`H-6`), iOS camera/photo usage descriptions (`H-7`).
- **HIGH Remaining (External/Infra):** SMTP email service for `forgot-password` (`H-8`), live Midtrans sandbox/production webhook test over public HTTPS, cloud hosting/SSL provisioning & Sentry error monitoring.
- **MEDIUM Remaining:** Replace public OpenStreetMap tile URLs in `flutter_map` (`gps_tracking_screen.dart`, `edit_profile_screen.dart`) with a commercial tile provider before high-traffic launch.

---

## 4. Database Structure & Migration Summary

- **Engine:** MySQL `8.0.30` InnoDB (`utf8mb4_unicode_ci`).
- **Tables (13):** `schema_migrations`, `id_sequences`, `users`, `services`, `promos`, `orders`, `payments`, `notifications`, `operational_hours`, `promo_claims`, `chat_messages`, `revoked_tokens`, `audit_logs`.
- **Integrity & Locking:** Foreign keys (`ON DELETE RESTRICT` on `payments -> orders` preventing paid ledger deletion, `409 Conflict` returned cleanly on paid order delete), `DECIMAL(12,2)` monetary columns, composite indexes, ACID `db.withTransaction()`, and deadlock-free single-row sequence locking (`nextSequenceCode`) verified under concurrent `Promise.all` order creations.
- **Migration Verification Result (`npm run migrate`):**
  - `users`: source `2` | MySQL `2` | missing `0`
  - `services`: source `9` | MySQL `9` | missing `0`
  - `promos`: source `4` | MySQL `4` | missing `0`
  - `orders`: source `6` | MySQL `6` | missing `0`
  - `payments`: source `6` | MySQL `6` | missing `0`
  - `notifications`: source `4` | MySQL `4` | missing `0`
  - `operationalHours`: source `7` | MySQL `7` | missing `0`
  - `promoClaims`: `0` | `0`, `chatMessages`: `0` | `0`
  - Original `db.json` retained untouched.

---

## 5. Tests, Builds & Security Audits Executed

| Target | Command | Result | Scope & Notes |
| :--- | :--- | :--- | :--- |
| **Backend MySQL Migration** | `npm --prefix "...\BACKEND" run migrate` | **PASS (exit 0)** | Migrated all rows from `db.json` to MySQL `sca_smart_laundry_v2` with `0` missing rows. |
| **Backend Database Backup** | `npm --prefix "...\BACKEND" run backup` | **PASS (exit 0)** | Exported verified snapshot to gitignored `BACKEND/backups/mysql-backup-*.json`. |
| **Backend API, Security, Concurrency & E2E Suite** | `npm --prefix "...\BACKEND" test` | **PASS (10/10, exit 0)** | Re-verified live against MySQL 8: healthcheck, prod `JWT_SECRET` guard, spoofed role lock, `HttpOnly` cookie + CSRF + MySQL JWT `jti` revocation on logout, OAuth forgery rejection, RBAC `403`, tracking IDOR `401`/`403`, concurrent `Promise.all` order creation uniqueness, input bounds, mock checkout prod `403`, and full Mobile -> MySQL -> Admin -> Mobile E2E lifecycle. |
| **Backend Dependency Audit** | `npm --prefix "...\BACKEND" audit --json` | **PASS (0 CVEs)** | `0` vulnerabilities (`total: 0`). |
| **Web Admin Dependency Audit** | `npm --prefix "...\FRONTEND-WEBSITE-main" audit --json` | **PASS (0 CVEs)** | `next@16.5.0`, `eslint-config-next@16.5.0`, `typescript@5.9.3`: `0` vulnerabilities (`total: 0`). |
| **Web Admin TypeScript & Prod Build** | `npx tsc --noEmit; npm run build` | **PASS (exit 0)** | Next.js `16.5.0` (Turbopack) compiled all 13 routes + `ƒ Proxy (Middleware)` with zero TypeScript/build errors. |
| **Mobile Static Analysis** | `dart analyze lib test` | **PASS (exit 0)** | `0` errors, `0` warnings (`3` info hints). |
| **Mobile Widget Tests** | `flutter test --no-pub` | **PASS (7/7, exit 0)** | All 7 tests in `test/widget_test.dart` passed. |
| **Mobile Web Release Build** | `flutter build web --no-pub --dart-define=API_BASE_URL=...` | **PASS (exit 0)** | Compiled `build\web` in `120.0s` (Wasm dry run succeeded). |
| **Mobile Android Release APK & AAB** | `flutter build apk --release --no-pub ...` & `flutter build appbundle --release --no-pub ...` | **PASS (exit 0)** | Built `app-release.apk` (`56.3 MB`) and `app-release.aab` (`54.5 MB`); verified APK Signature Scheme v2 (`CN=SCA Smart Laundry`, RSA 2048) via `apksigner verify`. |
| **Mobile iOS Release IPA** | *(Not Executed)* | **NOT VERIFIED** | Requires macOS/Xcode (`ios/Runner/Info.plist` permissions configured). |

---

## 6. Deployment Requirements (Environment Variable Names Only)

- **Backend:** `NODE_ENV`, `PORT`, `HOST`, `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_PASSWORD`, `DB_NAME`, `JWT_SECRET`, `JWT_EXPIRES_IN`, `CORS_ORIGIN`, `GOOGLE_CLIENT_ID`, `FACEBOOK_APP_ID`, `MIDTRANS_IS_PRODUCTION`, `MIDTRANS_SERVER_KEY`, `MIDTRANS_CLIENT_KEY`, `MIDTRANS_FINISH_URL`
- **Web Admin:** `NODE_ENV`, `BACKEND_INTERNAL_URL`
- **Mobile Release:** `API_BASE_URL` (via `--dart-define=API_BASE_URL=...`), plus local gitignored `android/key.properties` (`storePassword`, `keyPassword`, `keyAlias`, `storeFile`)

---

## 7. Final Launch Checklist

### Backend & Database Readiness
- [ ] **READY:** Migrated to MySQL `8.0.30` InnoDB (`001_initial_schema.sql`), ACID transactions, sequence locking, `revoked_tokens`, `audit_logs`, `migrate.js`, `backup.js`, `restore.js`.
- [ ] **READY:** `10/10` API, security, concurrency & E2E tests pass; `0` npm audit CVEs.
- [ ] **BLOCKED:** Password reset email (`POST /api/auth/forgot-password` needs SMTP/transactional email provider credentials).

### Admin Website Readiness
- [ ] **READY:** Next.js `16.5.0`, `0` npm audit CVEs, same-origin `/api/*` rewrite, `HttpOnly` cookie session, `middleware.ts` SSR guard, `logout` DB revocation, complete CRUD/CSV/filter/password handlers, and passing `next build`.

### Mobile Application Readiness
- [ ] **READY:** Auth-gated launch, `com.scasmartlaundry.app` application ID, PKCS12 release keystore & Gradle `release` signing (no debug fallback), HTTPS `network_security_config.xml`, iOS `Info.plist` permissions, legacy `/oauth/*` client secret form removed, signed `app-release.apk` & `app-release.aab` + `build\web` verified.
- [ ] **NEEDS FIX:** Replace public OSM tile server URLs with a production-licensed tile service prior to heavy public traffic.
- [ ] **NOT VERIFIED:** iOS `.ipa` archive build (requires macOS/Xcode).

### Infrastructure, Monitoring & Staging Readiness
- [ ] **READY (Configs Created):** `Dockerfile`s, `docker-compose.staging.yml`, `nginx.staging.conf`, `.env.*.staging.example`, `STAGING_RUNBOOK.md`.
- [ ] **BLOCKED / NOT VERIFIED:** Live cloud VPS/Docker host provisioning (Docker CLI not installed locally), TLS certificate issuance, live Midtrans webhook delivery over public HTTPS, Sentry error monitoring, and automated cloud backup cron scheduling.

---

## 8. Final Production Assessment

- **Is the system ready for public production right now?** **Not until external staging & production infrastructure are provisioned.** Every code, database, security CVE, Web Admin CRUD, and Android signed release build blocker in the repositories has been resolved and verified locally.
- **Required Before Go-Live (External Actions):**
  1. Provision staging/production cloud hosting, MySQL 8 instance, DNS + TLS certificates, and Sentry/uptime monitoring using `BACKEND/deploy/docker-compose.staging.yml` and `nginx.staging.conf`.
  2. Supply real secrets (`JWT_SECRET`, DB credentials, Midtrans Sandbox then Production keys, SMTP provider, Play Console upload keystore governance).
  3. Run live Midtrans webhook round-trip verification over public HTTPS and build iOS `.ipa` on macOS/Xcode if targeting Apple App Store.
- **Remaining Risks:** Public OSM tile rate limiting under customer traffic; live Midtrans HTTPS callback latency/retries until tested in staging.
