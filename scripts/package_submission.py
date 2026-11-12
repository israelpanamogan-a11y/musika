"""Package the project for submission.

Builds a clean zip containing only source, and verifies that nothing
sensitive or bulky slipped in (the submission zip previously included the
86 MB .venv, frontend/build, frontend/.dart_tool — which held a full Chrome
profile — and backend/.env).

Usage:
    python scripts/package_submission.py            # create dist/musika-submission.zip
    python scripts/package_submission.py --check    # verify only, do not write
"""
from __future__ import annotations

import argparse
import pathlib
import sys
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "dist" / "musika-submission.zip"

# Files and folders that must never be in the submission.
FORBIDDEN_DIR_NAMES = {
    ".venv", "venv", "__pycache__", ".pytest_cache", ".mypy_cache", ".ruff_cache",
    "build", ".dart_tool", ".idea", ".vscode", ".git", "node_modules",
    ".gradle", ".idea_modules", "dist", "coverage", ".eggs",
    # Runtime data — uploaded profile photos are never part of the source.
    "uploads",
}
FORBIDDEN_FILE_NAMES = {".env", ".DS_Store", "Thumbs.db"}

# Allowed exceptions: a folder named "build" inside docs, etc.
ALLOW_DIR_NAMES = {"build"}  # only if under docs/

# Explicitly included top-level entries.
INCLUDE_TOP = [
    "README.md",
    ".gitignore",
    "run_all.cmd",
    "run_backend.cmd",
    "run_frontend.cmd",
    "backend/app",
    "backend/alembic",
    "backend/tests",
    "backend/scripts",
    "backend/requirements.txt",
    "backend/pytest.ini",
    "backend/alembic.ini",
    "backend/Dockerfile",
    "backend/start.sh",
    "backend/docker-compose.yml",
    "backend/README.md",
    "backend/.env.example",
    "backend/.dockerignore",
    "frontend/lib",
    "frontend/test",
    "frontend/tool",
    "frontend/assets",
    "frontend/web",
    "frontend/pubspec.yaml",
    "frontend/pubspec.lock",
    "frontend/analysis_options.yaml",
    "frontend/.metadata",
    "frontend/README.md",
    "frontend/.gitignore",
    "docs",
    "old files",
    "scripts",
]

# Files inside `old files/` that must not travel.
OLD_FILES_EXCLUDE = {".env", "requirements.txt"}


def is_forbidden_dir(rel: pathlib.PurePosixPath) -> str | None:
    for part in rel.parts:
        if part in FORBIDDEN_DIR_NAMES:
            # `docs/.../build` would be fine, but nothing under docs uses that name
            return part
    return None


def collect() -> list[tuple[pathlib.Path, str]]:
    """Return (absolute_path, archive_name) for everything that should ship."""
    files: list[tuple[pathlib.Path, str]] = []
    for entry in INCLUDE_TOP:
        src = ROOT / entry
        if not src.exists():
            continue
        if src.is_file():
            if src.name in FORBIDDEN_FILE_NAMES:
                continue
            files.append((src, entry.replace("\\", "/")))
            continue
        for path in sorted(src.rglob("*")):
            if not path.is_file():
                continue
            rel = path.relative_to(ROOT)
            rel_posix = pathlib.PurePosixPath(rel.as_posix())
            if is_forbidden_dir(rel_posix):
                continue
            if path.name in FORBIDDEN_FILE_NAMES:
                continue
            if rel.parts[0] == "old" and path.name in OLD_FILES_EXCLUDE:
                continue
            if path.suffix in {".pyc", ".pyo"}:
                continue
            files.append((path, rel.as_posix()))
    return files


def verify(files: list[tuple[pathlib.Path, str]]) -> list[str]:
    """Return a list of problems found in the payload."""
    problems: list[str] = []
    total = 0
    for path, arc in files:
        total += path.stat().st_size
        parts = pathlib.PurePosixPath(arc).parts
        if any(p in FORBIDDEN_DIR_NAMES for p in parts):
            problems.append(f"forbidden directory in archive: {arc}")
        base = parts[-1]
        if base in FORBIDDEN_FILE_NAMES:
            problems.append(f"forbidden file in archive: {arc}")
        if base.endswith(".pyc"):
            problems.append(f"compiled bytecode in archive: {arc}")
        # A .env must never travel, but .env.example is required.
        if base == ".env":
            problems.append(f"secret file in archive: {arc}")
    # Scan text files for anything that looks like a live credential.
    # `.env.example` files are intentionally shipped and only ever contain
    # documented local-dev defaults, so they are not scanned for secrets.
    secret_patterns = [
        ("DATABASE_URL=", "a DATABASE_URL assignment"),
        ("SECRET_KEY=", "a SECRET_KEY assignment"),
        ("RESEND_API_KEY=", "a RESEND_API_KEY assignment"),
        ("SENTRY_DSN=", "a SENTRY_DSN assignment"),
    ]
    safe_value_tokens = (
        "example", "change-me", "dev-secret", "your-", "<", "xxx", "placeholder",
        "postgres:postgres", "musika-dev-secret", "do-not-use", "localhost", "127.0.0.1",
    )
    for path, arc in files:
        if path.suffix.lower() in {".png", ".jpg", ".jpeg", ".ttf", ".woff", ".woff2", ".ico", ".pyc"}:
            continue
        if path.name == ".env.example":
            continue
        try:
            text = path.read_text(encoding="utf-8", errors="ignore")
        except OSError:
            continue
        for needle, label in secret_patterns:
            for line in text.splitlines():
                stripped = line.strip()
                if not stripped.startswith(needle):
                    continue
                value = stripped.split(needle, 1)[1].strip().strip("\"'")
                if not value:
                    # An empty value is a placeholder, not a secret.
                    continue
                if any(tok in value for tok in safe_value_tokens):
                    continue
                problems.append(f"{arc} contains {label}: {stripped[:80]}")
    if total > 40 * 1024 * 1024:
        problems.append(f"archive is unexpectedly large: {total / 1024 / 1024:.1f} MB")
    return problems


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="verify only; do not write the zip")
    args = parser.parse_args()

    files = collect()
    total = sum(p.stat().st_size for p, _ in files)
    problems = verify(files)

    print(f"Files to package : {len(files)}")
    print(f"Uncompressed size: {total / 1024 / 1024:.2f} MB")

    if problems:
        print("\nPROBLEMS FOUND:")
        for p in problems:
            print(f"  - {p}")
        return 1

    print("Content check    : OK (no secrets, virtualenvs, build output or browser profiles)")

    if args.check:
        return 0

    OUT.parent.mkdir(parents=True, exist_ok=True)
    if OUT.exists():
        OUT.unlink()
    with zipfile.ZipFile(OUT, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for path, arc in files:
            zf.write(path, arc)
    print(f"\nWrote {OUT} ({OUT.stat().st_size / 1024 / 1024:.2f} MB)")

    # Re-open and confirm the archive really is clean.
    with zipfile.ZipFile(OUT) as zf:
        names = zf.namelist()
        bad = [
            n for n in names
            if pathlib.PurePosixPath(n).name in FORBIDDEN_FILE_NAMES
            or any(p in FORBIDDEN_DIR_NAMES for p in pathlib.PurePosixPath(n).parts)
        ]
    if bad:
        print("POST-WRITE CHECK FAILED:")
        for b in bad:
            print(f"  - {b}")
        return 1
    print("Archive re-check : OK")
    return 0


if __name__ == "__main__":
    sys.exit(main())
