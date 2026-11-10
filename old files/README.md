# Prototype v1 (archived) — the original Flask prototype

> **This is the first iteration of the project, kept as evidence for the
> methodology chapter (Chapter 3).** It is **not** the delivered system.
>
> The delivered system is `../backend` (FastAPI + PostgreSQL) with
> `../frontend` (Flutter web). See the root `README.md`.

## What this is

The original prototype: `app.py` (Flask, server-rendered templates, later
pointed at the local `musika` PostgreSQL database), `templates/`,
`static/css/style.css`, plus its requirements and env files. Archived
**2026-10-27**, when the project moved to FastAPI + Flutter.

## Why it is still in the repository

It documents the **iterative development** described in the project plan:
Prototype v1 (October, Flask) → Version 2 (late October to early November,
FastAPI + PostgreSQL + Flutter web) → Hardening (November) → Finalization.

It is also where the visual identity comes from: the colour palette and
component styling in the current front end were derived from
`static/css/style.css`.

## Running it (optional)

The `musika` database in your local PostgreSQL still holds its demo data and
is left untouched, so the old version can still be run for comparison. See
`RUN_ON_PHONE.md` and `README` notes in this folder.

```powershell
cd "old files"
pip install -r requirements.txt
python app.py     # http://127.0.0.1:5000
```

Note that it uses the **`musika`** database, while the current system uses
**`musika_api`**. They are separate and do not interfere.
