FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /srv

# Dependencies first so code edits don't reinstall the world.
COPY requirements.txt ./
RUN pip install -r requirements.txt

# App code (secrets and .venv are excluded by .dockerignore).
COPY . .

RUN chmod +x start.sh

EXPOSE 8000

# Healthcheck so the host can tell when the API is actually up.
# Uses $PORT because Render/Railway/Fly set it (start.sh honours it too).
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD python -c "import os,urllib.request,sys; p=os.environ.get('PORT','8000'); sys.exit(0 if urllib.request.urlopen(f'http://127.0.0.1:{p}/health', timeout=4).status==200 else 1)"

# Phase 6: migrate on deploy, then serve. PORT defaults to 8000.
CMD ["sh", "start.sh"]
