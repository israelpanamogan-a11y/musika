# Musika API (FastAPI) - Phase 1

Backend foundation: config, PostgreSQL schema (Alembic), JWT auth, `/health`, demo seed, tests.
The full root README (Flutter setup, phone run, troubleshooting) lands in Phase 5.

## Quickstart (Windows, native Postgres)

```
cd backend
py -3.12 -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
alembic upgrade head
python -m app.seed
uvicorn app.main:app --reload --port 8001
```

Open http://127.0.0.1:8001/docs

> Port **8001** (not 8000) — the CabaGo backend on this machine uses 8000.
> The frontend dev server uses port 3000 (see `run_backend.cmd` / `run_frontend.cmd`).

## Docker (Postgres 16)

```
docker compose up --build
docker compose exec api alembic upgrade head
docker compose exec api python -m app.seed
```

The container DB is exposed on host port **5433** (your local PG18 keeps 5432).

## Tests

```
pytest -q
```

Tests auto-create a `musika_test` database and reset it between tests.

## Acceptance checks (end-to-end, against a running API)

```
uvicorn app.main:app --reload --port 8001    # terminal 1
python scripts/acceptance.py         # terminal 2
python scripts/acceptance_auth.py    # terminal 3
```

- `acceptance.py` — full marketplace loop (post gig -> apply -> accept auto-books +
  auto-rejects others -> complete -> review -> invite -> permission walls ->
  dashboards -> withdraw). Expect `21/21 passed`.
- `acceptance_auth.py` — Phase 6 auth hardening (logout revokes refresh tokens,
  forgot-password never enumerates accounts, reset tokens stored hashed). Expect
  `9/9 passed`.

## Demo logins (password: password123)

| Email | Role |
| --- | --- |
| luna@musika.ph | musician |
| kiko@musika.ph | musician |
| sunset@bar.ph | client |
| star@label.ph | recruiter |
