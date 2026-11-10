# Musika — Phase 6 Deploy & Pilot

Everything needed to finish Phase 6. Work top to bottom — each step depends on the one before it.

- **What I already built and verified** → section 1
- **What only you can do** → sections 2–5 (marked **[YOU]**)

---

## 1. Done and verified on this machine

| Thing | How it was verified |
| --- | --- |
| Docker entrypoint runs migrations then serves | `sh start.sh` executed end-to-end: `alembic upgrade head` → uvicorn on `$PORT` → `GET /health` returned `{"status":"ok","database":"connected"}` |
| Container has no secrets/bloat | `backend/.dockerignore` added — without it `COPY . .` baked your **86 MB `.venv` and your `.env` (SECRET_KEY + DATABASE_URL)** into the image |
| Container health check | `HEALTHCHECK` in the Dockerfile, honours `$PORT` |
| Prod config fails fast | `ENVIRONMENT=production` aborts on dev `SECRET_KEY` / wildcard CORS / key < 32 bytes |
| Web build is self-hosted | `flutter build web --release --no-web-resources-cdn` → canvaskit + Inter served from your own domain, **0 external requests** (no gstatic, no Google Fonts) — matters for PH connectivity |
| Migrations | `alembic` head = `0002`; `alembic upgrade head` is idempotent and safe on every deploy |
| One-click blueprint | `render.yaml` creates the DB + API together |

**Remaining code risk: ~none.** The only untested path is the Docker *image build* itself (Docker Desktop wouldn't start headless here). The `Dockerfile` is standard and `start.sh` is proven, but the first `docker build` on Render is still a real first-run.

---

## 2. **[YOU] Create the Render resources** (~15 min)

### Option A — Blueprint (fastest)
1. Push this repo to GitHub.
2. Render → **New → Blueprint** → select the repo → **Apply**.
3. Render creates `musika-db` + `musika-api` and wires `DATABASE_URL` for you.
4. `SECRET_KEY` is auto-generated (`generateValue: true`).
5. **Edit two values** in the blueprint (or the service's Environment tab):
   - `CORS_ORIGINS` → `["https://<your-web-domain>"]`
   - `PUBLIC_WEB_URL` → `https://<your-web-domain>`

### Option B — Manual
1. Render → **New → PostgreSQL** → name `musika-db`, region **Singapore**, plan with **automatic backups ON**. Copy the **Internal Database URL**.
2. Render → **New → Web Service** → **Docker** → root dir `backend`, Dockerfile `backend/Dockerfile`.
   Env:
   - `DATABASE_URL` = the URL above (the app rewrites `postgres://` → `postgresql+asyncpg://` itself)
   - `ENVIRONMENT=production`
   - `SECRET_KEY` = random 32+ chars (`openssl rand -hex 32`)
   - `CORS_ORIGINS=["https://<your-web-domain>"]`
   - `PUBLIC_WEB_URL=https://<your-web-domain>`
   - optional `SENTRY_DSN`, `EMAIL_PROVIDER=resend`, `RESEND_API_KEY`
3. Health check path: `/health`. Wait for **Live**.

**Check it worked:** open `https://<api-domain>/health` → `{"status":"ok","database":"connected"}`
**Check the logs:** you should see `alembic upgrade head` then Uvicorn starting.

---

## 3. **[YOU] Deploy the web app** (~10 min)

```powershell
cd frontend
flutter build web --release --no-web-resources-cdn --dart-define=API_BASE_URL=https://<your-api-domain>/api/v1
```

Then either:
- **Render Static Site** — publish dir `frontend/build/web`, build command the same line above (needs Flutter on the builder; if it isn't there, use a manual deploy of the folder), or
- **Netlify / Vercel / Cloudflare Pages** — build command the same, publish dir `build/web`.

> `--no-web-resources-cdn` matters: without it Flutter pulls CanvasKit from `gstatic.com` at runtime, which is slow or blocked for many PH users.

**Verify:** open your web URL → home page renders → log in as `luna@musika.ph` / `password123` → gigs and musicians load (no CORS error in the console).

---

## 4. **[YOU] Domain + final wiring** (~10 min)

1. Buy a domain (e.g. `musika.ph`). **web** `CNAME` → static site, **api** `CNAME` → API service.
2. Set `CORS_ORIGINS=["https://<your-web-domain>"]` and `PUBLIC_WEB_URL=https://<your-web-domain>`, then **redeploy the API** (Render: Manual Deploy, or save the env var — it restarts).
3. Free uptime check on `https://<api-domain>/health` (UptimeRobot).
4. Send yourself a password reset on the live site → the email must arrive and the link must open `/reset-password`. If it only prints to the API log, `EMAIL_PROVIDER` is still `console`.

**Then run the full loop on the live site:** post a gig (client) → apply (musician) → accept → complete → review both ways → invite → accept.

---

## 5. **[YOU] Pilot** (2–4 weeks)

1. **One city.** Pick where you personally know people (seed suggests Manila / Cebu / Davao / CDO). Density beats breadth.
2. **Supply first:** 20–30 musicians (campus orgs, FB/Messenger music groups). Make them fill in profile + demo link.
3. **Then demand:** 5–10 venues with gigs they actually need filled. Post the first few yourself.
4. **Track:** musicians/week · applications→booked conversion · gigs filled rate · invites accepted rate · 30-day retention.
5. **Interview every user:** what almost stopped them signing up? Write the top 5.

**Phase 6 exit criteria — all four:**
- [ ] Public HTTPS URL, login + full loop working on it
- [ ] 20+ real musicians and 5+ real gigs
- [ ] 3+ real bookings that happened through the app
- [ ] Written top-5 user problems list

---

## 6. Local prod smoke test (run before you deploy)

```powershell
cd backend
$env:ENVIRONMENT="production"
$env:SECRET_KEY="a-real-random-secret-12345678901234567890"
$env:CORS_ORIGINS='["https://musika.ph"]'
.venv\Scripts\python.exe -c "from app.main import create_app; print('prod config ok')"
# Should now RAISE (dev key / wildcard CORS / short key are rejected):
$env:SECRET_KEY="musika-dev-secret-2026"; .venv\Scripts\python.exe -c "from app.main import create_app"
```

---

## 7. Auth, rate limiting, email (status)

**Built:**
- **Write-endpoint rate limiting** — post gig 10/h, apply 20/h, invite 20/h, review 10/h, keyed per user (not per IP, so a shared venue network can't lock everyone out). `WRITE_RATE_LIMIT` / `WRITE_RATE_WINDOW`.
- **Revocable sessions** — refresh tokens carry `token_version`; logout bumps it, killing every refresh token for that account. A password reset bumps it too.
- **Password reset** — `POST /auth/forgot-password` always returns 202 (never reveals whether an account exists) + `POST /auth/reset-password`. Single-use, expiring, **stored hashed** (SHA-256).
- **Email** — pluggable sender; `console` by default (prints the link), `resend` for real mail.

**Before scale:**
- Move the limiter to Redis if you run more than one API server.
- Email verification on signup (optional).

### Local ports (this machine)

| App | Port |
| --- | --- |
| Musika API | **8001** |
| Musika web dev | **3000** |
| CabaGo API | 8000 (different project — leave it) |
| Postgres | 5432 — `musika_api` (new), `musika` (old Flask), `musika_test` (tests) |

### Real email (Resend)

```powershell
# backend/.env or your host's env vars
EMAIL_PROVIDER=resend
RESEND_API_KEY=re_xxxxxxxx
EMAIL_FROM=Musika <no-reply@your-domain.ph>
PUBLIC_WEB_URL=https://your-web-domain
```
