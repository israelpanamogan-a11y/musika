# Musika — Phase 6 Deploy & Pilot (repo-side setup)

This file is everything that can be done in the repo. The parts only you can do (create host accounts, buy a domain, set real secrets, recruit real users) are marked **[YOU]**.

Assumption: **web-first** (Flutter web). You need a public API URL + a public web URL, both HTTPS.

---

## 1. What changed in the repo for Phase 6

- Backend fails fast in `ENVIRONMENT=production` if `SECRET_KEY` is still the dev default or `CORS_ORIGINS` is still `["*"]` (`backend/app/core/config.py`).
- Sentry is wired: set `SENTRY_DSN` to enable; empty = disabled (`backend/app/main.py`).
- Docker runs migrations on deploy: `backend/start.sh` does `alembic upgrade head` then `uvicorn … --port ${PORT:-8000}`. The `Dockerfile` CMD calls it.
- `backend/.env.example` documents prod vars (`ENVIRONMENT`, `SENTRY_DSN`, `PORT`).
- Frontend title/meta set to Musika (`frontend/web/index.html`).
- Privacy/Terms stubs: `docs/privacy.md`, `docs/terms.md` (**must be reviewed by a qualified person for RA 10173 before launch — not legal advice**).

---

## 2. Recommended host: Render (one dashboard for API + DB + static web)

> Check each provider's current pricing/limits before choosing. Render is suggested because it bundles Postgres + a Web Service (Docker) + a Static Site. Railway/Fly.io work the same way.

### A. Database (managed Postgres) **[YOU]**
1. Render → New → PostgreSQL. Enable **automatic backups**.
2. Copy the **Internal Database URL** (Render gives `postgres://…`). The API accepts it (`postgres://` → `postgresql+asyncpg://` automatically).

### B. API (Docker Web Service) **[YOU]**
1. Render → New → Web Service → deploy from GitHub, **root directory `backend`**, or a Docker deploy pointing at `backend/Dockerfile`.
2. Env (set in dashboard, **never** in git):
   - `DATABASE_URL` = the Postgres URL above
   - `ENVIRONMENT=production`
   - `SECRET_KEY` = **[YOU]** generate a random 32+ char secret (e.g. `openssl rand -hex 32` or a password manager)
   - `CORS_ORIGINS=["https://<your-web-domain>"]`
   - `SENTRY_DSN` = **[YOU, optional]** from sentry.io
3. Health check: `/health` — expect `{"status":"ok","database":"connected"}`.
4. Logs: confirm `alembic upgrade head` runs (see `backend/start.sh`), then Uvicorn starts. Test with `curl <api-url>/health`.

### C. Web (static site) **[YOU]**
1. Build locally:
   ```powershell
   cd frontend
   flutter build web --release --dart-define=API_BASE_URL=https://<your-api-domain>/api/v1
   ```
2. Render → New → Static Site → **Publish directory `build/web`**, build command `flutter build web --release --dart-define=API_BASE_URL=https://<your-api-domain>/api/v1` (needs Flutter installed on the builder; if unavailable, upload the `build/web` folder from your machine as a manual deploy).
3. Open the web URL, log in as `luna@musika.ph` / `sunset@bar.ph` / `star@label.ph` (`password123`), run the loop: post gig → apply → accept → complete → review → invite.

### D. Domain **[YOU]**
1. Buy a domain (e.g. `musika.ph`). Point **web** `CNAME` → your static site, **API** `CNAME` → API service.
2. Update `CORS_ORIGINS` to the final web domain, redeploy the API.
3. Add an uptime check on `https://<api-domain>/health` (e.g. UptimeRobot, free tier).

### Local prod smoke (before you deploy)
```powershell
cd backend
$env:ENVIRONMENT="production"; $env:SECRET_KEY="a-real-random-secret-12345678901234567890"; $env:CORS_ORIGINS='["https://musika.ph"]'
python -c "from app.main import create_app; print('prod config ok')"
# Deliberate failure check (should raise):
# $env:SECRET_KEY="musika-dev-secret-2026"; python -c "from app.main import create_app"
```

---

## 3. Rate limiting, refresh tokens, email (Phase 6 notes)

- **Rate limiter is in-memory** (resets on restart, single process). Fine for one server. If you run >1 server or see abuse, move to Redis or the host's edge limiter — the store is `app/core/deps.py` (`_RATE_BUCKETS`).
- **Refresh tokens aren't revocable** (14 days). Before scale: store a token ID + `token_version` on `users` and check on `/auth/refresh`. See plan §4.5.
- **Email** (password reset + welcome) isn't built yet. When you pick a transactional provider, add those endpoints + keys, then wire `SENTRY_DSN`-style env vars. Until then, pilot users can contact you directly.

---

## 4. Pilot plan (concrete)

1. **One city.** Pick the one where you personally know people (seed suggests Manila/Cebu/Davao/Cagayan de Oro). Density beats breadth.
2. **Supply first:** 20–30 musicians (campus orgs, FB/Messenger music groups). Get them to fill profiles + demo links.
3. **Then demand:** 5–10 venues/organizers with real gigs they need filled. Post the first few yourself if needed.
4. **Watch:** musicians/week, applications→booked conversion, gigs filled rate, invites accepted rate, 30-day retention.
5. **Talk to everyone:** what almost stopped sign-up? Write the top-5 problems.

**Phase 6 exit:** Public HTTPS URL • 20+ real musicians + 5+ real gigs • 3+ real bookings through the app • written top-5 problems list.
