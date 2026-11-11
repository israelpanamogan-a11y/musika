"""Live acceptance for Phase 6 auth hardening (logout revocation + password reset).

Usage (backend must be running):
    uvicorn app.main:app --reload        # terminal 1
    python scripts/acceptance_auth.py    # terminal 2

Checks: logout revokes refresh tokens, refresh is dead afterwards, forgot-password
never enumerates accounts, reset tokens are stored hashed, invalid/weak reset
requests are rejected.
"""
import asyncio
import json
import os
import urllib.error
import urllib.request

import asyncpg

# Point at a different API with MUSIKA_API=http://127.0.0.1:8021 (used by the
# clean-setup check, which runs the API on a scratch port).
HOST = os.environ.get("MUSIKA_API", "http://127.0.0.1:8001")
BASE = HOST.rstrip("/") + "/api/v1"
ROOT = HOST.rstrip("/")
PASSWORD = "password123"


def call(method, path, body=None, token=None, base=None):
    url = (base or BASE) + path
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}")


steps = []


def ok(label, cond, extra=""):
    steps.append((label, bool(cond)))
    print(("PASS " if cond else "FAIL ") + label + (f"  {extra}" if extra else ""))


email = "acceptance6@test.ph"
call("POST", "/auth/signup", {"role": "musician", "name": "Accept Six", "email": email,
                              "password": PASSWORD, "location": "Manila"})

# --- logout revokes refresh tokens
_, pair = call("POST", "/auth/login", {"email": email, "password": PASSWORD})
ok("login works", "access_token" in pair)

s, _ = call("POST", "/auth/logout", {"refresh_token": pair["refresh_token"]})
ok("logout returns 200", s == 200, str(s))

s, body = call("POST", "/auth/refresh", {"refresh_token": pair["refresh_token"]})
ok("refresh token revoked after logout", s == 401, f"{s} {body.get('code')}")

s, _ = call("GET", "/auth/me", token=pair["access_token"])
ok("access token still valid until expiry", s == 200, str(s))

# --- password reset flow
s, _ = call("POST", "/auth/forgot-password", {"email": email})
ok("forgot-password returns 202", s == 202, str(s))

s, _ = call("POST", "/auth/forgot-password", {"email": "doesnotexist@test.ph"})
ok("unknown email also returns 202 (no enumeration)", s == 202, str(s))


async def token_row():
    # Read the same database the API is using, so this check works against a
    # scratch database (clean-setup check) as well as the normal one.
    dsn = os.environ.get(
        "DATABASE_URL",
        "postgresql://postgres:postgres@localhost:5432/musika_api",
    )
    dsn = dsn.replace("postgresql+asyncpg://", "postgresql://")
    conn = await asyncpg.connect(dsn)
    row = await conn.fetchrow(
        "SELECT token_hash, expires_at FROM password_reset_tokens WHERE user_id = "
        "(SELECT id FROM users WHERE email = $1) ORDER BY created_at DESC LIMIT 1",
        email,
    )
    await conn.close()
    return row


row = asyncio.run(token_row())
ok("reset token stored (hashed only)", row is not None and len(row["token_hash"]) == 64,
   f"hash_len={len(row['token_hash']) if row else 0}")

s, body = call("POST", "/auth/reset-password", {"token": "not-a-real-token", "password": "brandnew123"})
ok("invalid reset token rejected (400)", s == 400, f"{s} {body.get('code')}")

s, body = call("POST", "/auth/reset-password", {"token": "not-a-real-token", "password": "short"})
ok("short password rejected (422)", s == 422, str(s))

failed = [s for s in steps if not s[1]]
print("\n" + "=" * 60)
print(f"PHASE 6 AUTH ACCEPTANCE: {len(steps) - len(failed)}/{len(steps)} passed")
if failed:
    print("FAILED:", [f[0] for f in failed])
else:
    print("ALL PHASE 6 AUTH CHECKS PASSED")

