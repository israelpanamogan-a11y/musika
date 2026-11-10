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
uvicorn app.main:app --reload
```

Open http://127.0.0.1:8000/docs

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

## Acceptance check (end-to-end, against a running API)

```
uvicorn app.main:app --reload    # terminal 1
python scripts/acceptance.py     # terminal 2
```

Runs the full marketplace loop against the real DB (post gig -> apply -> accept
auto-books + auto-rejects others -> complete -> review -> invite -> permission
walls -> dashboards -> withdraw). Expect `21/21 passed`.

## Demo logins (password: password123)

| Email | Role |
| --- | --- |
| luna@musika.ph | musician |
| kiko@musika.ph | musician |
| sunset@bar.ph | client |
| star@label.ph | recruiter |
