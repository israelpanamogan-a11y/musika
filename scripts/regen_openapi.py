r"""Regenerate docs/openapi.json from the live FastAPI app.

Usage:
    cd backend
    .venv\Scripts\python.exe ..\scripts\regen_openapi.py
"""
import json
import pathlib
import sys

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = REPO_ROOT / "docs" / "openapi.json"

sys.path.insert(0, str(REPO_ROOT / "backend"))

from app.main import create_app  # noqa: E402

spec = create_app().openapi()
OUT.write_text(json.dumps(spec, indent=2) + "\n", encoding="utf-8")
print(f"Wrote {OUT} ({len(spec['paths'])} paths)")
for path in sorted(spec["paths"]):
    methods = ",".join(sorted(m.upper() for m in spec["paths"][path]))
    print(f"  {methods:<22} {path}")
