# SCA Smart Laundry — Full System Audit & Production Readiness Report

**Report Updated:** 2026-12-06 (Post-Remediation Checkpoint — Work Paused & Saved)  
**System Scope:** SCA Smart Laundry (Customer Mobile App, Admin Web Platform, Backend REST API, MySQL 8 Database Layer)  
**Assessment Verdict:** **PARTIALLY REMEDIATED — NOT YET READY FOR PRODUCTION LAUNCH**  
*(Critical MySQL migration, `HttpOnly` cookie architecture, JWT revocation, Web Admin CRUD completion, Backend `0` CVE remediation, and Android/iOS release configuration are complete; remaining blockers are Web Admin Next.js `16.5.0` network package upgrade + build verification, Android release Gradle artifact download on stable internet, external production secrets, and cloud staging deployment).*

---

## 1. Project Overview

### 1.1 Active Architecture & Repositories

| Layer | Technology Stack | Root Path | Current State |
| :--- | :--- | :--- | :--- |
| **User Platform (Mobile)** | Flutter (Dart SDK `^3.13.1`), Material 3, `http`, `shared_preferences`, `flutter_map`, `latlong2`, `geolocator`, `image_picker`, `url_launcher`, `webview_flutter` | `d:\FRONTEND-MOBILE-main` | Release keystore + `applicationId` + HTTPS config + `Info.plist` + OAuth cleanup complete |
| **Admin Platform (Web)** | Next.js (`16.4.2` / `package.json` pending `16.5.0` upgrade completion), React `19`, TypeScript `5.9.3`, Lucide Icons | `D:\Semester 3 TI\Pemrograman Web Framework\FULLSTACK WEB-LAUNDRY\FRONTEND-WEBSITE-main\FRONTEND-WEBSITE-main` | `HttpOnly` same-origin proxy + `middleware.ts` + full CRUD handlers complete |
| **Backend API** | Node.js ESM, Express `^4.21.2`, `mysql2`, `cookie-parser`, `bcryptjs`, `jsonwebtoken`, `cors`, `dotenv`, `morgan` | `D:\Semester 3 TI\Pemrograman Web Framework\FULLSTACK WEB-LAUNDRY\BACKEND` | Migrated to MySQL 8 + `0` `npm audit` CVEs + `10/10` tests passing |
| **Database** | MySQL `8.0.30` InnoDB UTF8MB4 (`sca_smart_laundry_v2`, configurable via `DB_NAME`) | `BACKEND/database/migrations/001_initial_schema.sql` | Active runtime (`db.json` preserved untouched as migration source) |

### 1.2 Component & Data-Flow Overview

```mermaid
flowchart LR
    Mobile["Customer Mobile App<br/>(Flutter / com.scasmartlaundry.app)"] -->|HTTPS/JSON + Bearer JWT| API["Backend REST API<br/>(Express :5000 /api/*)"]
    WebAdmin["Admin Web Dashboard<br/>(Next.js :3000 + middleware.ts)"] -->|Same-Origin /api/* Rewrite + HttpOnly Cookie + CSRF Header| API
    API -->|mysql2/promise Pool + ACID Transactions| MySQL[("MySQL 8.0 InnoDB<br/>(12 Normalized Tables)")]
    API -->|Snap API Charge & Webhook| Midtrans["Midtrans Payment Gateway"]
    API -->|Token Verification| OAuth["Google OAuth2 / Meta Graph API"]
```

---

## 2. Audit Findings & Remediation Status

| # | Original Problem | Root Cause | Solution Implemented | Files Modified / Added | Current Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **1** | Flat-file JSON DB (`db.json`) | `src/models/db.js` stored all entities in one JSON file without transactions, locks, or FK constraints | Migrated all 9 collections into MySQL `8.0.30` (`sca_smart_laundry_v2`, 12 InnoDB tables) with `mysql2/promise` pool, ACID `withTransaction`, atomic `id_sequences`, `audit_logs`, `revoked_tokens`, `migrate.js`, `backup.js`, `restore.js`; `db.json` preserved untouched | `BACKEND/database/migrations/001_initial_schema.sql`, `src/models/db.js`, `src/config/env.js`, `src/scripts/migrate.js`, `backup.js`, `restore.js`, `seed.js`, `src/server.js`, all 12 controllers | **READY** |
| **2** | Backend `body-parser` High CVE (CVSS 7.5) | Express transitive dependency `<1.20.9` | Ran `npm audit fix`; verified `npm audit --json` returns `0` vulnerabilities | `BACKEND/package-lock.json`, `package.json` | **READY** |
| **3** | Web Admin JWT in `localStorage` & client-only guard | `lib/api.ts` stored `sca_auth_token` in `localStorage`; no Next.js SSR redirect; hardcoded admin password in `login/page.tsx` | Added same-origin `/api/*` rewrite (`next.config.mjs`), server-side `middleware.ts`, `HttpOnly; SameSite=Lax` cookies (`sca_session`), `X-Requested-With` CSRF & Origin validation, DB-backed JWT `jti` revocation on `logout`, and cleared hardcoded login credentials | `WEB/next.config.mjs`, `middleware.ts`, `lib/api.ts`, `components/AuthGuard.tsx`, `app/login/page.tsx`, `app/(admin)/logout/page.tsx`, `BACKEND/src/middlewares/auth.middleware.js`, `src/utils/jwt.js`, `src/controllers/auth.controller.js` | **READY** *(Verify final `next build` after Next upgrade)* |
| **4** | Web Admin 9 npm audit CVEs (`next`, `cross-spawn`) | `next` pinned to `^16.4.2` & `typescript@7.0.2` conflicted with `eslint-config-next@16.5.0` peers | Downgraded TypeScript cleanly to `5.9.3`; upgrade to `next@16.5.0` paused during transient network failure (`ECONNRESET`) | `WEB/package.json` | **NEEDS FIX** |
| **5** | Web Admin incomplete CRUD/export/filter handlers | `layanan-harga`, `info-promo`, `pembayaran`, `kelola-pesanan`, `profil-admin` lacked create/edit/delete/export/filter/password handlers | Implemented Service & Promo create/edit/toggle/delete modals + CSV exports, Payment row selection Delete + `PaymentCalendar` date-range filtering, Order Delete (with Lunas ledger guard `409`), and Admin Change Password form | `app/(admin)/layanan-harga/page.tsx`, `info-promo/page.tsx`, `pembayaran/page.tsx`, `kelola-pesanan/page.tsx`, `profil-admin/page.tsx` | **READY** *(Verify runtime + `next build` after pause)* |
| **6** | Critical API Security Bypasses (OAuth, Tracking IDOR, Mock Checkout, Auth Rate Limit, Input Bounds) | Unverified OAuth emails/tokens, `optionalAuth` tracking, unguarded mock checkout in prod, missing rate limiting, raw `req.body` mass assignment | Server-side Google/Facebook token verification + Admin social-login block; `authenticate` + ownership check (`403`/`404`) on tracking; `403` prod guard on mock checkout; auth rate limiter (`30/15m`); field whitelists & numeric bounds | `auth.controller.js`, `tracking.routes.js`, `tracking.controller.js`, `payment.controller.js`, `service.controller.js`, `promo.controller.js`, `order.controller.js`, `rateLimit.middleware.js`, `app.js`, `env.js` | **READY** |
| **7** | Mobile Release Config & Auth Bypass | `ScreenPreviewShell` bypassed login; Android `com.example...` ID & debug release signing; cleartext HTTP allowed; iOS camera/gallery keys missing; legacy `/oauth/*` secret inputs | Auth-gated default boot (`DashboardScreen` / `LoginScreen`); set `applicationId = "com.scasmartlaundry.app"`; generated gitignored PKCS12 release keystore + `key.properties` + `proguard-rules.pro` (`debug` signing forbidden in release); added `network_security_config.xml` HTTPS enforcement + `https` `<queries>`; updated `ios/Runner/Info.plist`; removed `/oauth/*` client secret UI | `MOBILE/lib/main.dart`, `android/app/build.gradle.kts`, `proguard-rules.pro`, `AndroidManifest.xml`, `network_security_config.xml`, `key.properties.example`, `.gitignore`, `ios/Runner/Info.plist`, `lib/services/auth_service.dart`, `lib/widgets/social_auth_dialog.dart` | **READY** *(Signed APK build needs retry on network)* |
| **8** | Signed Android APK/AAB Release Build | Network `Connection reset` / DNS failure fetching Flutter release artifacts from `storage.googleapis.com` (`task-959`) | Release Gradle config & keystore ready; build execution blocked on external network connectivity | `android/app/build.gradle.kts` | **NOT VERIFIED** *(Retry when internet stable)* |
| **9** | Staging Deployment Infrastructure | Missing containerization, reverse proxy TLS config, and backup/restore runbook | Added `Dockerfile` for Backend & Web Admin, `docker-compose.staging.yml`, `nginx.staging.conf`, `.env.*.staging.example`, and `STAGING_RUNBOOK.md` | `BACKEND/Dockerfile`, `WEB/Dockerfile`, `deploy/docker-compose.staging.yml`, `deploy/nginx.staging.conf`, `deploy/.env.*.staging.example`, `deploy/STAGING_RUNBOOK.md` | **READY (Templates)** |

---

## 3. Issue Priority Summary

- **CRITICAL Resolved:** JSON DB -> MySQL 8 migration (`C-1`), OAuth bypass (`C-2`), Tracking IDOR (`C-3`), Mock Payment prod bypass (`C-4`), Android placeholder ID & debug signing config (`C-5`), Mobile preview auth bypass (`C-7`).
- **CRITICAL Remaining:** Upgrade Web Admin `next@16.5.0` & resolve remaining `npm audit` vulnerabilities (`C-6`), plus verify signed Android APK/AAB output on stable network.
- **HIGH Resolved:** `HttpOnly` cookie auth + SSR `middleware.ts` + CSRF (`H-1`), JWT `jti` revocation on logout (`H-2`), Production `JWT_SECRET` guard (`H-3`), Auth rate limiting (`H-4`), Backend `body-parser` `0` CVEs (`H-5`), Web Admin CRUD/export/filter/password completion (`H-6`), iOS camera/photo usage descriptions (`H-7`).
- **HIGH Remaining (External/Infra):** SMTP email service for `forgot-password` (`H-8`), live Midtrans sandbox/production webhook test over public HTTPS, cloud hosting/SSL provisioning & Sentry error monitoring.

---

## 4. Database Structure & Migration Summary

- **Engine:** MySQL `8.0.30` InnoDB (`utf8mb4_unicode_ci`).
- **Tables (12):** `schema_migrations`, `id_sequences`, `users`, `services`, `promos`, `orders`, `payments`, `notifications`, `operational_hours`, `promo_claims`, `chat_messages`, `revoked_tokens`, `audit_logs`.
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
| **Backend API, Security, Concurrency & E2E Suite** | `npm --prefix "...\BACKEND" test` | **PASS (10/10, exit 0)** | Ran against isolated MySQL test DBs (`sca_smart_laundry_test` & `sca_smart_laundry_test_e2e`): verified live MySQL healthcheck, prod `JWT_SECRET` guard, spoofed role lock, `HttpOnly` cookie + CSRF + MySQL JWT `jti` revocation on logout, OAuth forgery rejection, RBAC `403`, tracking IDOR `401`/`403`, concurrent `Promise.all` order creation uniqueness, input bounds, mock checkout prod `403`, and full Mobile -> MySQL -> Admin -> Mobile E2E flow. |
| **Backend Dependency Audit** | `npm --prefix "...\BACKEND" audit --json` | **PASS (0 CVEs)** | Fixed `body-parser` High CVE via `npm audit fix`. |
| **Web Admin TypeScript** | `npx tsc --noEmit` | **PASS (exit 0)** | Zero TypeScript errors across `HttpOnly` proxy, `middleware.ts`, and all 5 updated CRUD pages. |
| **Web Admin Dependency Audit & Build** | `npm install next@16.5.0 ...` | **PAUSED / NEEDS FIX** | `typescript@5.9.3` installed; Next `16.5.0` upgrade & `next build` verification paused (`next` binary requires `npm install` completion on stable network). |
| **Mobile Static Analysis** | `dart analyze lib test` | **PASS (exit 0)** | `0` errors, `0` warnings after OAuth/auth cleanup (`3` info lints). |
| **Mobile Widget Tests** | `flutter test --no-pub` | **PASS (7/7, exit 0)** | All 7 tests passing. |
| **Mobile Web Release Build** | `flutter build web --no-pub` | **PASS (exit 0)** | Compiled prior to final OAuth cleanup (`87.1s`). *(Re-run recommended after cleanup).* |
| **Mobile Android Release APK/AAB** | `flutter build apk --release --no-pub ...` | **NOT VERIFIED (Network Error)** | Keystore & `build.gradle.kts` configured cleanly; Gradle failed downloading `storage.googleapis.com` native release JARs due to `Connection reset` / DNS failure. |
| **Mobile iOS Release IPA** | *(Not Executed)* | **NOT VERIFIED** | Requires macOS/Xcode (`Info.plist` camera/photo keys added). |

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
- [ ] **READY:** Same-origin `/api/*` rewrite + `HttpOnly` cookie session + `middleware.ts` SSR guard + `logout` DB revocation + complete CRUD/CSV/filter/password handlers on all 5 admin pages.
- [ ] **NEEDS FIX:** Complete `next@16.5.0` & `eslint-config-next@16.5.0` install, verify `npm audit` clears all 9 CVEs, and re-run `npm run build`.

### Mobile Application Readiness
- [ ] **READY:** Auth-gated launch, `com.scasmartlaundry.app` application ID, PKCS12 release keystore & Gradle `release` signing (no debug fallback), HTTPS `network_security_config.xml`, iOS `Info.plist` permissions, legacy `/oauth/*` client secret form removed.
- [ ] **NEEDS FIX:** Replace public OSM tile server URLs with a production-licensed tile service.
- [ ] **NOT VERIFIED:** Signed Android `.apk` / `.aab` release build (failed on network artifact fetch) and iOS `.ipa` build (requires macOS/Xcode).

### Infrastructure, Monitoring & Staging Readiness
- [ ] **READY (Configs Created):** `Dockerfile`s, `docker-compose.staging.yml`, `nginx.staging.conf`, `.env.*.staging.example`, `STAGING_RUNBOOK.md`.
- [ ] **NOT VERIFIED:** Live Docker/staging deployment on cloud host, TLS certificate issuance, Midtrans webhook delivery over public HTTPS, Sentry monitoring, and external cron backup execution.

---

## 8. Final Production Assessment

- **Is the system ready for public production?** **No.** While the architectural foundations (MySQL 8 relational database, transactional integrity, `HttpOnly` + JWT revocation auth, API security hardening, Admin CRUD completion, and Android release signing config) are in place, **must-do pre-launch items remain**:
  1. Complete Web Admin `next@16.5.0` upgrade + `npm audit` + `npm run build` verification.
  2. Retry and verify signed Android `flutter build apk --release` & `flutter build appbundle --release` once internet connectivity to `storage.googleapis.com` is stable.
  3. Deploy staging stack (`deploy/docker-compose.staging.yml`), provision real cloud MySQL + TLS + Midtrans Sandbox/Live keys + SMTP, and verify end-to-end mobile + web flows over HTTPS before switching `MIDTRANS_IS_PRODUCTION=true`.
- **Remaining Risks:** Public OSM tile usage policy limits under real mobile traffic; live network/webhook behavior of Midtrans still untested against a public HTTPS endpoint.
