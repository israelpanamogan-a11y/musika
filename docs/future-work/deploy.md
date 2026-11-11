# Future work — deployment (not part of this project)

> **This project is not deployed.** Musika is a school project that runs
> locally for demonstration and evaluation. Nothing here is required for the
> submission, the demo, or the defense.
>
> This file is kept as a **record of the engineering work that was completed
> in preparation for a possible launch**, and as a reference for Chapter 5
> (Conclusion and Recommendations). It is also genuinely useful if the project
> is extended later.
>
> The pieces below are already built and verified, so a future deploy would be
> configuration rather than development.

## What was already prepared

| Piece | State |
| --- | --- |
| `backend/Dockerfile` | Docker image; `start.sh` runs `alembic upgrade head` then serves on `$PORT`. Verified end-to-end locally. |
| `backend/.dockerignore` | Keeps `.venv` (86 MB) and `.env` (secrets) out of the image. |
| `backend/start.sh` | Migrations-on-deploy entrypoint. |
| `backend/.env.example` | Documents every production environment variable. |
| `render.yaml` | Blueprint for a Render web service (`DATABASE_URL` prompted). |
| Prod config guard | `ENVIRONMENT=production` aborts on a dev `SECRET_KEY`, wildcard CORS, or a key under 32 bytes. |
| Sentry hook | `SENTRY_DSN` — empty means disabled. |
| Email sender | `EMAIL_PROVIDER=resend` for real mail; `console` prints the message. |
| Managed-Postgres URL support | `?sslmode=require` is translated for asyncpg (`tests/test_database_url.py`). |
| Self-hosted web build | `--no-web-resources-cdn` bundles CanvasKit and fonts — no third-party CDN at runtime. |

## If it were launched

1. **Database** — managed PostgreSQL (Neon free plan is permanent and needs no
   card; Render's *free* Postgres is deleted after 30 days, so it is unsuitable).
2. **API** — Render/Railway/Fly web service from `backend/Dockerfile`.
3. **Web** — `frontend/build/web` on any static host. **The host must rewrite
   unknown paths to `index.html`**, because Musika uses path URLs (`/gigs`,
   `/dashboard`, `/musicians/:id`) and a browser refresh on any route
   otherwise returns 404. Ready-made configs are included:
   - Netlify / Cloudflare Pages — `frontend/web/_redirects` (copied into the
     published folder automatically by Flutter)
   - Netlify — `frontend/netlify.toml`
   - Vercel — `frontend/vercel.json`
   - Render Static Site — the `routes:` rewrite in `render.yaml`
4. **Secrets** — real `SECRET_KEY`, `CORS_ORIGINS` limited to the real web
   origin, `PUBLIC_WEB_URL` for reset links, a transactional email provider.
5. **Ops** — uptime monitoring on `/health`, error tracking, and a distributed
   rate limiter (the current one is in-process).
6. **Legal** — a real privacy policy, terms of service, and a Data Privacy Act
   (RA 10173) compliance review.

## Also listed as future work

Payment handling and commission · messaging and notifications · profile photos
and audio demos · identity verification · native mobile apps.


---
