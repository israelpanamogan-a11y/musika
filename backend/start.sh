#!/bin/sh
# Phase 6: run migrations on each deploy, then start the API.
# Honors $PORT (Render/Railway/Fly set it); defaults to 8000.
set -e
alembic upgrade head
exec uvicorn app.main:app --host 0.0.0.0 --port "${PORT:-8000}"
