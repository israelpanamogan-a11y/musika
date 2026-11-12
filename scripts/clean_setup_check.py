"""Clean-setup verification.

The project plan requires that "all automated tests pass on a clean setup" and
that a clean-setup run is done "following the README step by step". This script
does exactly that, and it does it against the artefact that is actually
submitted: it packages the project, unpacks it into a scratch directory, and
then follows the README from zero.

Steps performed:
  1. Build the submission package (scripts/package_submission.py)
  2. Unpack it into a scratch directory
  3. Create a brand-new, empty database
  4. Create a brand-new virtualenv and install requirements from scratch
  5. Write .env from .env.example, pointing at the new database
  6. alembic upgrade head  (migrations on an empty database)
  7. python -m app.seed
  8. pytest
  9. start the API on a scratch port and run both acceptance scripts
 10. flutter build web (release)

Usage:
    python scripts/clean_setup_check.py            # full run
    python scripts/clean_setup_check.py --keep     # keep the scratch dir
    python scripts/clean_setup_check.py --skip-frontend
"""
from __future__ import annotations

import argparse
import os
import pathlib
import re
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCRATCH = pathlib.Path(os.environ.get("TEMP", "/tmp")) / "musika-clean-setup"
DB_NAME = "musika_clean"
API_PORT = 8021
DB_URL = f"postgresql+asyncpg://postgres:postgres@localhost:5432/{DB_NAME}"

results: list[tuple[str, bool, str]] = []


def step(name: str, ok: bool, detail: str = "") -> None:
    results.append((name, ok, detail))
    print(("  PASS  " if ok else "  FAIL  ") + name + (f"  {detail}" if detail else ""), flush=True)


def output_tail(proc, lines: int = 12) -> str:
    """Last few meaningful lines of a command's output, for failure detail."""
    text = ((proc.stdout or "") + "\n" + (proc.stderr or "")).strip()
    keep = [ln for ln in text.splitlines() if ln.strip()][-lines:]
    return " | ".join(keep)[:400]


def run(cmd, cwd, env=None, timeout=1800, quiet=True):
    merged = {**os.environ, **(env or {})}
    proc = subprocess.run(
        cmd,
        cwd=str(cwd),
        env=merged,
        capture_output=True,
        text=True,
        timeout=timeout,
    )
    if not quiet and proc.stdout:
        print(proc.stdout[-3000:])
    return proc


def wait_for_health(url: str, seconds: int = 90) -> bool:
    deadline = time.time() + seconds
    while time.time() < deadline:
        try:
            with urllib.request.urlopen(url, timeout=4) as r:
                if r.status == 200:
                    return True
        except Exception:
            time.sleep(1)
    return False


def _alembic_revision(output: str) -> str:
    """Pull the revision id out of `alembic current` / `alembic heads` output.

    Both print a line like "0003 (head)". Comparing the two against each
    other means a new migration does not break this check.
    """
    for line in (output or "").splitlines():
        line = line.strip()
        match = re.match(r"^([0-9A-Za-z_]+)(?:\s+\(head\))?$", line)
        if match:
            return match.group(1)
    return ""


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--keep", action="store_true", help="keep the scratch directory")
    parser.add_argument("--skip-frontend", action="store_true", help="skip the flutter build step")
    args = parser.parse_args()

    print("\n=== Musika clean-setup check ===\n")

    # --- 1 & 2: package and unpack ------------------------------------------
    print("1. Packaging the submission and unpacking it to a scratch directory")
    pkg = run([sys.executable, "scripts/package_submission.py"], ROOT, quiet=False)
    step("submission package builds", pkg.returncode == 0)
    if pkg.returncode != 0:
        return 1
    zip_path = ROOT / "dist" / "musika-submission.zip"
    if SCRATCH.exists():
        shutil.rmtree(SCRATCH, ignore_errors=True)
    SCRATCH.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(zip_path) as zf:
        zf.extractall(SCRATCH)
    unpacked = SCRATCH / "README.md"
    step("package unpacks with a README at the root", unpacked.exists())

    backend = SCRATCH / "backend"
    step("backend source is present", (backend / "app" / "main.py").exists())
    step("frontend source is present", (SCRATCH / "frontend" / "lib" / "main.dart").exists())
    step("no virtualenv came in the package", not (backend / ".venv").exists())
    step("no .env came in the package", not (backend / ".env").exists())

    # --- 3: fresh database ---------------------------------------------------
    print("\n2. Creating a brand-new empty database")
    import asyncpg

    async def make_db():
        admin = await asyncpg.connect("postgresql://postgres:postgres@localhost:5432/postgres")
        await admin.execute(f'DROP DATABASE IF EXISTS "{DB_NAME}" WITH (FORCE)')
        await admin.execute(f'CREATE DATABASE "{DB_NAME}"')
        await admin.close()

    try:
        asyncio_run(make_db())
        step(f"database {DB_NAME} created empty", True)
    except Exception as exc:
        step(f"database {DB_NAME} created empty", False, str(exc)[:120])
        return 1

    # --- 4: fresh virtualenv ------------------------------------------------
    print("\n3. Creating a fresh virtualenv and installing requirements")
    py = backend / ".venv" / "Scripts" / "python.exe"
    if not py.exists():
        v = run([sys.executable, "-m", "venv", str(backend / ".venv")], backend)
        step("virtualenv created", v.returncode == 0)
    else:
        step("virtualenv created", True)

    pip = run([str(py), "-m", "pip", "install", "--quiet", "--upgrade", "pip"], backend)
    inst = run([str(py), "-m", "pip", "install", "--quiet", "-r", "requirements.txt"], backend, timeout=1800)
    step("requirements installed from scratch", inst.returncode == 0, inst.stderr[-160:] if inst.returncode else "")

    # --- 5: .env ------------------------------------------------------------
    print("\n4. Writing .env from .env.example")
    env_path = backend / ".env"
    template = (backend / ".env.example").read_text(encoding="utf-8")
    env_path.write_text(
        template.replace(
            "postgresql+asyncpg://postgres:postgres@localhost:5432/musika_api", DB_URL
        ),
        encoding="utf-8",
    )
    step(".env created from .env.example", env_path.exists())
    step(".env points at the new database", DB_NAME in env_path.read_text(encoding="utf-8"))

    env = {
        "DATABASE_URL": DB_URL,
        "SECRET_KEY": "clean-setup-check-secret-key-0123456789abcdef",
        "CORS_ORIGINS": '["http://127.0.0.1:3000"]',
        "ENVIRONMENT": "dev",
    }

    # --- 6: migrations ------------------------------------------------------
    print("\n5. Running migrations on the empty database")
    mig = run([str(py), "-m", "alembic", "upgrade", "head"], backend, env=env)
    step("alembic upgrade head on an empty database", mig.returncode == 0, mig.stderr[-200:] if mig.returncode else "")
    # Compare the current revision with the head revision, rather than
    # hard-coding a number — a new migration must not break this check.
    cur = run([str(py), "-m", "alembic", "current"], backend, env=env)
    heads = run([str(py), "-m", "alembic", "heads"], backend, env=env)
    cur_rev = _alembic_revision(cur.stdout)
    head_rev = _alembic_revision(heads.stdout)
    step(
        "alembic is at head",
        bool(cur_rev) and cur_rev == head_rev,
        f"current={cur_rev or '?'} head={head_rev or '?'}",
    )

    # --- 7: seed ------------------------------------------------------------
    print("\n6. Seeding demo data")
    seed = run([str(py), "-m", "app.seed"], backend, env=env)
    step("app.seed completes", seed.returncode == 0, seed.stderr[-200:] if seed.returncode else "")

    async def counts():
        conn = await asyncpg.connect(DB_URL.replace("+asyncpg", ""))
        out = {}
        for t in ("users", "gigs", "applications", "invites", "reviews", "musician_profiles"):
            out[t] = await conn.fetchval(f"SELECT COUNT(*) FROM {t}")
        await conn.close()
        return out

    try:
        c = asyncio_run(counts())
        step("seed produced rows", c["users"] == 12 and c["gigs"] == 6, str(c))
    except Exception as exc:
        step("seed produced rows", False, str(exc)[:120])
        c = {}

    # --- 8: tests -----------------------------------------------------------
    print("\n7. Running the test suite")
    # The tests drop and recreate every table, so they must never point at the
    # seeded database. They get their own scratch database.
    test_env = {
        **env,
        "DATABASE_URL": DB_URL.replace(DB_NAME, "musika_clean_test"),
        "TEST_DATABASE_URL": DB_URL.replace(DB_NAME, "musika_clean_test"),
    }
    t = run([str(py), "-m", "pytest", "-q"], backend, env=test_env, timeout=1800)
    pytest_line = (t.stdout or "").strip().splitlines()[-1] if (t.stdout or "").strip() else ""
    step("pytest passes", t.returncode == 0, pytest_line)

    # --- 9: API + acceptance ------------------------------------------------
    print("\n8. Starting the API and running the acceptance scripts")
    proc = subprocess.Popen(
        [str(py), "-m", "uvicorn", "app.main:app", "--host", "127.0.0.1", "--port", str(API_PORT)],
        cwd=str(backend),
        env={**os.environ, **env},
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )
    try:
        healthy = wait_for_health(f"http://127.0.0.1:{API_PORT}/health")
        step("API becomes healthy on a scratch port", healthy)

        api_env = {"MUSIKA_API": f"http://127.0.0.1:{API_PORT}", "DATABASE_URL": DB_URL}
        a1 = run([str(py), "scripts/acceptance.py"], backend, env=api_env)
        step("acceptance.py passes", a1.returncode == 0, output_tail(a1))
        a2 = run([str(py), "scripts/acceptance_auth.py"], backend, env=api_env)
        step("acceptance_auth.py passes", a2.returncode == 0, output_tail(a2))
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=15)
        except Exception:
            proc.kill()

    # --- 10: frontend -------------------------------------------------------
    if not args.skip_frontend:
        print("\n9. Building the web front end")
        flutter = shutil.which("flutter")
        if not flutter:
            step("flutter build web", False, "flutter not on PATH - skipped")
        else:
            pg = run([flutter, "pub", "get"], SCRATCH / "frontend", timeout=900)
            step("flutter pub get succeeds", pg.returncode == 0, output_tail(pg, 3))
            b = run(
                [flutter, "build", "web", "--release", "--no-web-resources-cdn",
                 "--dart-define=API_BASE_URL=http://127.0.0.1:8021/api/v1"],
                SCRATCH / "frontend", timeout=1800,
            )
            step("flutter build web succeeds", b.returncode == 0, output_tail(b, 3))
            web = SCRATCH / "frontend" / "build" / "web"
            step("web bundle contains the bundled font",
                 (web / "assets" / "assets" / "fonts" / "Inter-Regular.ttf").exists())
            # --no-web-resources-cdn bundles canvaskit locally. The gstatic URL
            # still appears in the bootstrap source, but only on the branch that
            # is disabled by useLocalCanvasKit - so assert on that flag and on
            # the presence of the local files, not on the absence of a string.
            step("web bundle contains canvaskit locally",
                 (web / "canvaskit" / "canvaskit.wasm").exists())
            bundle_js = web / "flutter_bootstrap.js"
            bootstrap = bundle_js.read_text(encoding="utf-8", errors="ignore") if bundle_js.exists() else ""
            step("web bundle is configured to use the local canvaskit",
                 '"useLocalCanvasKit":true' in bootstrap,
                 "" if '"useLocalCanvasKit":true' in bootstrap else "useLocalCanvasKit is not set")

    # --- summary ------------------------------------------------------------
    print("\n=== Summary ===")
    failed = [r for r in results if not r[1]]
    for name, ok, detail in results:
        print(("  PASS  " if ok else "  FAIL  ") + name + (f"  {detail}" if detail else ""))
    print(f"\n{len(results) - len(failed)}/{len(results)} steps passed")

    # Cleanup: drop the scratch databases and directory.
    async def drop_db():
        admin = await asyncpg.connect("postgresql://postgres:postgres@localhost:5432/postgres")
        for name in (DB_NAME, DB_NAME + "_test"):
            await admin.execute(f'DROP DATABASE IF EXISTS "{name}" WITH (FORCE)')
        await admin.close()

    try:
        asyncio_run(drop_db())
    except Exception:
        pass
    if not args.keep:
        shutil.rmtree(SCRATCH, ignore_errors=True)
    else:
        print(f"\nScratch directory kept at {SCRATCH}")

    return 1 if failed else 0


def asyncio_run(coro):
    import asyncio

    return asyncio.run(coro)


if __name__ == "__main__":
    sys.exit(main())
