<p align="center">
  <img src="mobile/icon-golden.png" alt="Virtual Queue logo" width="104" />
</p>

<h1 align="center">Virtual Queue</h1>

<p align="center">
  <strong>Real-time virtual queue management for barbershops, clinics, restaurants, government offices, and service desks.</strong><br />
  Customers scan an in-shop QR code to join a line and receive live turn alerts. Staff manage queues in real time from any phone or browser.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Backend-Laravel%2011-FF2D20?style=flat-square&logo=laravel&logoColor=white" alt="Laravel 11" />
  <img src="https://img.shields.io/badge/App-Flutter%20(Android%20%7C%20iOS%20%7C%20Web)-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Realtime-Laravel%20Reverb-222222?style=flat-square" alt="Laravel Reverb" />
  <img src="https://img.shields.io/badge/Database-MySQL%208-4479A1?style=flat-square&logo=mysql&logoColor=white" alt="MySQL 8" />
</p>

---

## App Screenshots

### Staff Dashboard & Queue Management

| Live Queues | Manage Queues | Manage Services |
| :---: | :---: | :---: |
| <img src="docs/real_photos/dashboard-live.png" alt="Live queues dashboard" width="240" /> | <img src="docs/real_photos/dashboard-queues.png" alt="Manage queues tab" width="240" /> | <img src="docs/real_photos/dashboard-services.png" alt="Manage services tab" width="240" /> |
| Golden header, 42pt daily code card, pill tabs, charcoal panel, and stat rings. | Create, rename, pause, activate, or delete queues on the fly. | Manage services and average durations that power live wait estimates. |

### Staff Tools & Shop Configuration

| Printable QR Poster | Shop Settings | Add Walk-in Customer |
| :---: | :---: | :---: |
| <img src="docs/real_photos/qr-poster.png" alt="QR poster screen" width="240" /> | <img src="docs/real_photos/shop-settings.png" alt="Shop settings sheet" width="240" /> | <img src="docs/real_photos/add-walk-in.png" alt="Add walk-in sheet" width="240" /> |
| Compact controls above an always-light PNG poster with black QR on white. | Grouped, keyboard-safe sheet with helper text and fixed Save bar. | Quickly add walk-in customers with optional service, phone, party size, and notes. |

### Onboarding, Sign In & Customer QR Scanner

| Staff Sign In | 4-Step Shop Onboarding | Customer QR Scanner |
| :---: | :---: | :---: |
| <img src="docs/real_photos/staff-sign-in.png" alt="Staff sign in screen" width="240" /> | <img src="docs/real_photos/shop-onboarding.png" alt="Shop onboarding screen" width="240" /> | <img src="docs/real_photos/qr-scanner.png" alt="QR scanner screen" width="240" /> |
| Centered form with inline validation and Sanctum session persistence. | Business-type presets, consistent step progress, and fixed bottom action. | Camera viewfinder with torch/flip controls and manual shop-code fallback. |

---

## Architecture

```mermaid
flowchart LR
    subgraph Client["Flutter App (/mobile — Android, iOS, Web)"]
        UI["Customer & Staff Screens\n(Manrope + Material 3 Light/Dark)"]
        State["Riverpod + GoRouter + Dio"]
        WS["Pure-Dart Reverb Client\n(Pusher Protocol v7)"]
        Native["QR Scanner · Local Alerts\nAudio & Haptics · Soft GPS"]
    end

    subgraph Server["Laravel 11 Backend (/backend)"]
        API["REST API\n/api/public/* & /api/staff/*"]
        Reverb["Laravel Reverb\nticket.{uuid} · private-shop.{id}"]
        Jobs["Queue Worker & Scheduler\nSMS · No-Shows · Daily Reset · PII Cleanup"]
        DB[("MySQL 8")]
    end

    UI --> State --> API --> DB
    State <--> WS <--> Reverb
    UI --> Native
    API --> Reverb
    API --> Jobs --> DB
```

### Repository Layout

```text
.
├── backend/              # Laravel 11 REST API, Sanctum auth, Reverb, queue jobs & tests
├── mobile/               # Flutter app (Android, iOS, Web), Manrope fonts & platform icons
├── docker/               # PHP container Dockerfile
├── docs/real_photos/     # Real app screenshots showcased in README
└── docker-compose.yml    # Local php, reverb, worker, and mysql services
```

---

## Key Features

### Customer Flow
- **Zero-account check-in**: Scan an in-shop QR poster (`/s/:slug`) with the built-in camera scanner or enter the shop slug.
- **Physical presence protection**: Rotating 4-digit **in-shop daily code** plus an optional non-blocking ~150m soft GPS check.
- **Duplicate prevention & recovery**: One active ticket per device token or normalized phone number per shop; reopening a shop link automatically restores an active ticket.
- **Live tracking & alerts**: Subscribes to Reverb channel `ticket.{uuid}` (with 10s polling fallback), displaying live position, estimated wait time, and triggering local notifications, chime audio, and haptic alerts when near or called.

### Staff & Owner Flow
- **4-step shop onboarding** (`/staff/register`): Creates the shop, initial queues and services (with presets for barbershops, clinics, government offices, restaurants, and general desks), and owner account in a single transaction.
- **Real-time queue board** (`/staff/dashboard`): Syncs over authenticated private channel `private-shop.{shopId}`. Displays a charcoal queue panel with circular `StatRing` indicators (`Waiting`, `Called`, `In service`), highlights the queue needing action in gold, and supports **Add walk-in**, **Call next**, **Start service**, **Mark done**, **Move back N**, **Skip**, and **Remove**.
- **Queue, Service & Shop management**: Full CRUD for queues and services, confirmed daily-code rotation, grouped shop settings (`no_show_minutes`, `notify_before_count`, GPS coordinates), and high-res PNG **QR Poster** export.

### Automated Maintenance
Scheduled in [backend/routes/console.php](backend/routes/console.php):
- `tickets:process-no-shows` *(every minute)* — Marks overdue `called` tickets as `no_show` based on each shop's `no_show_minutes` and broadcasts live updates.
- `queues:daily-reset` *(hourly)* — Rotates `daily_code` and closes previous-day stale tickets per shop timezone so ticket numbering resets to `#1`.
- `tickets:anonymize-old --days=30` *(daily at 02:00)* — Scrubs customer PII (`customer_name`, `customer_phone`, `device_token`, `notes`) after 30 days while retaining aggregate records.

---

## API Overview

| Scope | Method & Endpoint | Description |
| :--- | :--- | :--- |
| **System** | `GET /api/health` | API & database connectivity check |
| **Public** | `GET /api/public/shops/{slug}` | Active queues (with wait counts), services & active-ticket recovery |
| **Public** | `POST /api/public/shops/{slug}/tickets` | Join queue (daily code verified, rate-limited, duplicate-safe) |
| **Public** | `GET /api/public/tickets/{uuid}` | Live ticket status, position, and wait estimate |
| **Public** | `POST /api/public/tickets/{uuid}/cancel` | Customer self-cancellation (verified by `device_token`) |
| **Staff Auth** | `POST /api/staff/register` · `login` · `logout` · `GET /me` | Sanctum Bearer authentication & onboarding |
| **Staff** | `GET /api/staff/dashboard` · `PATCH /shop` · `POST /shop/daily-code` | Live shop snapshot, settings & daily code rotation |
| **Staff** | `CRUD /api/staff/queues` · `CRUD /api/staff/services` | Manage queues and service durations |
| **Staff** | `POST /api/staff/tickets/walk-in` · `call-next` · `start` · `done` · `skip` · `move-back` · `DELETE` | Full ticket lifecycle actions |
| **Realtime** | `POST /api/broadcasting/auth` | Private Reverb channel authorization (`private-shop.{shopId}`) |

---

## Brand Identity & App Icons

<p align="center">
  <img src="mobile/icon-golden.png" alt="Golden primary icon" width="76" />
  &nbsp;&nbsp;&nbsp;
  <img src="mobile/icon-dark.png" alt="Charcoal dark icon" width="76" />
  &nbsp;&nbsp;&nbsp;
  <img src="mobile/icon-white.png" alt="Light icon" width="76" />
</p>

- **Design System**: Material 3 light & dark themes built with central `AppThemeTokens` (`#F8D061` golden accent, `#222222` charcoal, `#FBF9F7` / `#F3EEEA` warm light surfaces) and bundled **Manrope** typography (weights 400–800) with tabular figures.
- **Android**: Legacy `mipmap-mdpi` through `mipmap-xxxhdpi` launcher icons plus Android 8+ adaptive icon (`mipmap-anydpi-v26/ic_launcher.xml`, safe-zone `drawable-*/ic_launcher_foreground.png`, `#F8D061` background).
- **iPhone / iOS**: Complete 15-size `AppIcon.appiconset` (20pt–1024pt) flattened to solid RGB `#F8D061` (no alpha channel).
- **Web**: `mobile/web/favicon.png` and `mobile/web/icons/Icon-*.png` (including maskable PWA icons).

---

## Getting Started

### 1. Start the Backend (`/backend`)

#### Option A — Docker Compose
```bash
docker compose up --build
docker compose exec php php artisan migrate --seed
```
- API: `http://localhost:8000/api/health`
- Reverb WebSockets: `ws://localhost:8080`

#### Option B — Local PHP & MySQL
1. Configure `backend/.env` (`DB_*`, `REVERB_*`, `CORS_ALLOWED_ORIGINS`, `SMS_ENABLED`, `SMS_DRIVER`).
2. Migrate and seed the demo shop:
   ```bash
   cd backend && php artisan migrate --seed
   ```
3. Run the API server, Reverb server, and queue worker in separate terminals:
   ```bash
   cd backend && php artisan serve --host=127.0.0.1 --port=8000
   ```
   ```bash
   cd backend && php artisan reverb:start --host=0.0.0.0 --port=8081
   ```
   ```bash
   cd backend && php artisan queue:work --tries=3 --sleep=3
   ```

> **Seeded Demo Shop (`DemoShopSeeder`)**
> - **Shop slug**: `classic-cuts` (`/s/classic-cuts`)
> - **Daily code**: `4821`
> - **Staff account**: `owner@classiccuts.test` / `password`

### 2. Run the Flutter App (`/mobile`)

```bash
cd mobile && flutter pub get
```

- **Web (Chrome)** *(use `REVERB_PORT=8081` for local PHP, or omit for Docker port `8080`)*:
  ```bash
  cd mobile && flutter run -d chrome --web-port=5174 --dart-define=REVERB_PORT=8081
  ```
- **Android Emulator** *(defaults to `10.0.2.2` automatically)*:
  ```bash
  cd mobile && flutter run -d android --dart-define=REVERB_PORT=8081
  ```
- **iOS Simulator / Custom Backend**:
  ```bash
  cd mobile && flutter run --dart-define=API_URL=http://localhost:8000/api --dart-define=REVERB_HOST=localhost --dart-define=REVERB_PORT=8080 --dart-define=REVERB_APP_KEY=vq-local-reverb-key
  ```

#### Configuration Flags (`--dart-define`)

| Flag | Default (iOS / Web) | Default (Android) |
| :--- | :--- | :--- |
| `API_URL` | `http://localhost:8000/api` | `http://10.0.2.2:8000/api` |
| `REVERB_HOST` | `localhost` | `10.0.2.2` |
| `REVERB_PORT` | `8080` | `8080` |
| `REVERB_SCHEME` | `http` | `http` |
| `REVERB_APP_KEY` | `vq-local-reverb-key` | `vq-local-reverb-key` |
| `PUBLIC_WEB_BASE_URL` | Current web origin (or `http://localhost:5174`) | `http://localhost:5174` |

---

## Testing & Verification

```bash
# Backend feature & unit test suite (44 tests)
cd backend && php artisan test

# Flutter static analysis, unit/widget tests (13 tests), and web production build
cd mobile && flutter analyze && flutter test && flutter build web
```
