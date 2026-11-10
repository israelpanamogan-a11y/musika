# Musika — Good music. Great people. Find your mix.

Musika is a marketplace for Filipino musicians. Musicians find gigs, venues (clients) post them, and recruiters invite talent. All prices are in Philippine pesos (₱). MVP: FastAPI + PostgreSQL backend, Flutter **web** frontend (mobile-friendly, desktop-ready).

Tagline: **Good music. Great people. Find your mix.**

## What you can do in the MVP (Finish line A: Phases 2–5)

1. **Post a gig** as a client/recruiter.
2. **Apply** as a musician with a message + demo link.
3. **Accept** as the gig owner — the gig auto-books and other pending applicants are rejected (single DB transaction, `SELECT … FOR UPDATE`).
4. **Complete** the gig, then **review** each other. The musician's average rating updates.
5. **Invite** a musician as a recruiter; the musician accepts or declines.

Roles: `musician` / `client` (venues, organisers) / `recruiter` (labels, producers).

## Prerequisites

- Python 3.12+ (`py -3.12` on Windows)
- PostgreSQL 16+ (local `postgres` user on `localhost:5432`)
- Flutter 3.x + Dart (https://docs.flutter.dev) — Chrome for `flutter run -d chrome`
- Git (for the repo hygiene flow)

## Fastest way to run it

Two double-clickable scripts. The first one creates the venv and installs everything on first run.

```powershell
run_backend.cmd     # API  -> http://127.0.0.1:8001/docs
run_frontend.cmd    # Web  -> http://127.0.0.1:3000  (opens Chrome)
```

Run them in **two separate windows**. Login with `luna@musika.ph` / `password123`.

## Manual quickstart

### 1 — Backend: venv, deps, env
```powershell
cd backend
py -3.12 -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
# Edit .env if your Postgres password differs (default: postgres/postgres, db: musika_api)
```

### 2 — Database: migrate + seed
```powershell
alembic upgrade head
python -m app.seed
# Seed: 8 musicians, 2 clients, 2 recruiters, 6 gigs, applications, invites, reviews
```
To reseed from scratch: `python -m app.seed --force`

### 3 — Backend: run the API
```powershell
uvicorn app.main:app --reload --port 8001
```
- API docs: http://127.0.0.1:8001/docs
- Health: http://127.0.0.1:8001/health

> **Ports:** Musika uses **8001** for the API and **3000** for the Flutter web dev server, because
> the CabaGo backend on this machine already owns port 8000. (`run_backend.cmd` / `run_frontend.cmd`
> already use these.) Change both if you prefer.

Docker (Postgres 16, port 5433 on host):
```powershell
docker compose up --build
docker compose exec api alembic upgrade head
docker compose exec api python -m app.seed
```

Production build (self-hosted, no CDN — see `docs/deploy.md`):
```powershell
cd frontend
flutter build web --release --no-web-resources-cdn --dart-define=API_BASE_URL=https://<your-api-domain>/api/v1
```

### 4 — Frontend: deps + run in Chrome
```powershell
cd ..\frontend
flutter pub get
flutter run -d chrome --web-port 3000 --dart-define=API_BASE_URL=http://127.0.0.1:8001/api/v1
```
Or just run `run_backend.cmd` and `run_frontend.cmd` from the project root — they use these settings.

### 5 — Try the loop (3 tabs/accounts)
1. Log in as `sunset@bar.ph` (client) → Post a gig.
2. Log in as `luna@musika.ph` (musician) → Find it → Apply.
3. Back as client → View applicants → Accept (gig becomes **booked**).
4. Mark complete → both leave a review.
5. Log in as `star@label.ph` (recruiter) → Musicians → Invite → musician accepts in Invites.

## Demo logins (password for all: `password123`)

| Email | Role |
| --- | --- |
| `luna@musika.ph` | musician (Luna Acoustic) |
| `kiko@musika.ph` | musician (DJ Kiko Beats) |
| `marco@musika.ph` | musician (Marco Mendoza) |
| `aria@musika.ph` | musician (Aria Santos) |
| `sunset@bar.ph` | client (Sunset Bar) |
| `club@cebubeats.ph` | client (Cebu Beats Club) |
| `star@label.ph` | recruiter (Star Label PH) |
| `opm@records.ph` | recruiter (OPM Records) |

Auto-signup also works: **Sign up** picks musician/client/recruiter and logs you straight in.

## Phase 6 — Deploy & pilot
See **docs/deploy.md** for the full checklist (Render: API + Postgres + static web, plus Railway/Fly alternatives), prod secrets/CORS, migrations-on-deploy, Sentry/uptime, and the 1-city pilot plan. The backend now aborts in `ENVIRONMENT=production` if `SECRET_KEY` or `CORS_ORIGINS` are still dev defaults. Privacy/Terms stubs are in `docs/privacy.md` + `docs/terms.md` (get a qualified RA 10173 review before launch).

## Tests

```powershell
# Backend (needs Postgres; auto-creates musika_test)
cd backend
.venv\Scripts\activate
pytest -q
# Expected: 52 passed (auth, auth hardening, health, musicians, gigs, applications, invites, reviews, dashboard, rate limits)

# End-to-end acceptance (API must be running + seeded)
python scripts/acceptance.py
# Expected: ACCEPTANCE: 21/21 passed
python scripts/acceptance_auth.py
# Expected: PHASE 6 AUTH ACCEPTANCE: 9/9 passed

# Frontend (widget tests for login/signup/gig detail; counter demo is gone)
cd ..\frontend
flutter analyze
flutter test
# Expected: No issues found; 8 passed

# Optional: regenerate the visual baselines (homepage, header, footer, gigs, login)
flutter test tool/render_preview.dart --update-goldens
```

Web build:
```powershell
flutter build web --release
```

## Project structure

| Folder | What lives here |
| --- | --- |
| `backend/app/routers/` | FastAPI routers in the style of `auth.py` — musicians, gigs, applications, invites, reviews, dashboard |
| `backend/app/schemas/` | Pydantic request/response models; lists return `{items, total, limit, offset}` |
| `backend/app/models/` | SQLAlchemy models: users, musician_profiles, gigs, applications, invites, reviews |
| `backend/alembic/` | Migration `0001_initial` (native enums, trigram + genre indexes) |
| `backend/tests/` | Pytest suite, self-resetting `musika_test` DB |
| `frontend/lib/core/` | Theme (Musika brand from old CSS), Dio API client + 401 refresh, token storage, router, shared widgets |
| `frontend/lib/features/` | Screens: home, gigs, musicians, dashboard, profile, applications, invites, reviews |
| `frontend/assets/fonts/` | Inter variable font (bundled — no CDN dependency) |
| `frontend/tool/` | Visual-regression renderer (`render_preview.dart`) — see `docs/design-system.md` |
| `docs/` | `lean-canvas.md`, `design-system.md`, regenerated `openapi.json` |
| `old files/` | Archived Flask prototype (behavior reference only) |

## API map (all under `/api/v1`)

- `GET /musicians`, `GET /musicians/{id}`, `GET/PUT /profile/me`
- `GET /gigs`, `GET /gigs/{id}`, `POST /gigs`, `PUT /gigs/{id}`, `POST …/cancel`, `POST …/complete`
- `POST /gigs/{id}/applications`, `GET …/applications`, `GET /applications/mine`
- `POST /applications/{id}/accept|reject|withdraw`
- `POST /invites`, `GET /invites/mine`, `POST /invites/{id}/accept|decline`
- `POST /gigs/{id}/reviews`, `GET /dashboard`, plus `POST /auth/*` and `GET /health`

See `docs/openapi.json` (regenerated) and http://127.0.0.1:8001/docs.

Key server-side rules (never UI-only): only the gig owner edits/views applicants/accepts; only musicians apply (not to own gigs or non-open gigs); accept is one transaction with a row lock (no double-book); reviews only after completion by participants; no self-invites; no duplicate pending invites; logout revokes all refresh tokens; password reset tokens are single-use and stored hashed.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| `password authentication failed for user "postgres"` | Put your local password in `backend/.env` `DATABASE_URL`. |
| `database "musika_api" does not exist` | Create it (`CREATE DATABASE musika_api;`) then `alembic upgrade head`. |
| `Could not connect to the API` in the browser | Backend not running, or open `http://127.0.0.1:8001/health` first. Check `--dart-define=API_BASE_URL`. |
| Flutter web shows white page | Run `flutter clean; flutter pub get`, then `flutter run -d chrome --web-port 3000`. |
| `Rate limited (429)` in tests | Rate buckets reset per test via `conftest.py` (`_RATE_BUCKETS.clear()`). In prod the limiter is in-memory (see Phase 6 notes). |
| Tests fail to create `musika_test` | Ensure Postgres is up; tests create the DB as `postgres`. Confirm `DATABASE_URL` in `backend/.env` / `DATABASE_URL` env. |
| Port 8000 busy / wrong app responds | **8000 belongs to CabaGo.** Musika uses 8001 (API) and 3000 (web). Check with `Get-NetTCPConnection -LocalPort 8000`. |
| Password reset link points at the wrong place | Set `PUBLIC_WEB_URL` in `backend/.env` to your frontend URL (local: `http://127.0.0.1:3000`). |

## Repo hygiene

- Root `.gitignore` keeps secrets and build output out: `backend/.env` (only `.env.example` travels), `.venv/`, `.pytest_cache/`, `frontend/build/`, `frontend/.dart_tool/` (which once held a full Chrome profile).
- Initialize git and push to a **private** repo:
  ```powershell
  git init
  git add -A
  git commit -m "Musika MVP: Phase 2–5 (backend + Flutter web + tests + docs)"
  git remote add origin <your-private-repo-url>
  git push -u origin main
  ```
- If you zip the project, zip only `backend/` source, `frontend/lib`, `frontend/pubspec.yaml`, `docs/` and the READMEs.

## Known MVP limits (fine for Finish line A)

- In-memory rate limiter (single process) and non-revocable refresh tokens — harden before real users (Phase 6).
- Default `SECRET_KEY` and `CORS_ORIGINS=["*"]` are dev-only; replace in production.
- No profile photos, messaging, or notifications yet (Phase 8).
