# Musika API (FastAPI) - Phase 1

Backend foundation: config, PostgreSQL schema (Alembic), JWT auth, `/health`, demo seed, tests.
The full root README (Flutter setup, phone run, troubleshooting) lands in Phase 5.

## Quickstart (Windows, native Postgres)

```powershell
cd backend
# Only create the environment if it is not there yet - see the warning below.
if not exist ".venv\Scripts\python.exe" { py -3.12 -m venv .venv }
.venv\Scripts\activate
pip install -r requirements.txt
alembic upgrade head
python -m app.seed
uvicorn app.main:app --reload --port 8001
```

Open http://127.0.0.1:8001/docs

> Port **8001** (not 8000) — the CabaGo backend on this machine uses 8000.
> The frontend dev server uses port 3000 (see `run_backend.cmd` / `run_frontend.cmd`).

> ### Do not re-create an existing `.venv`
>
> Running `python -m venv .venv` over an environment that already exists
> **reppoints it at a different Python but leaves the installed packages
> alone**. The compiled parts (`asyncpg`, `greenlet`, `pydantic-core`,
> `sqlalchemy`) then no longer match the interpreter, and the API fails at
> import time with errors like:
>
> ```
> ModuleNotFoundError: No module named 'asyncpg.protocol.protocol'
> ImportError: The SQLAlchemy asyncio module requires that the Python
>             'greenlet' library is installed.
> ```
>
> The fix is to reinstall the packages with the environment's own pip:
>
> ```powershell
> .venv\Scripts\python.exe -m pip install --force-reinstall --no-cache-dir -r requirements.txt
> ```
>
> To start completely fresh, delete the folder first:
> `Remove-Item -Recurse -Force .venv` and then run the block above.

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
