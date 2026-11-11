"""End-to-end acceptance check against a running API.

Usage (backend must be running and seeded):
    uvicorn app.main:app --reload        # terminal 1
    python scripts/acceptance.py         # terminal 2

Exercises the full marketplace loop against the real database:
health -> login -> post gig -> apply -> accept (auto-book + auto-reject)
-> complete -> review both ways -> rating update -> recruiter invite
-> permission walls -> per-role dashboards -> withdraw.
"""
import json
import os
import urllib.error
import urllib.request

# Point at a different API with MUSIKA_API=http://127.0.0.1:8021 (used by the
# clean-setup check, which runs the API on a scratch port).
HOST = os.environ.get("MUSIKA_API", "http://127.0.0.1:8001")
BASE = HOST.rstrip("/") + "/api/v1"
ROOT = HOST.rstrip("/")
PASSWORD = "password123"


def call(method, path, body=None, token=None, expect=None, base=None):
    url = (base or BASE) + path
    data = json.dumps(body).encode() if body is not None else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(req, timeout=20) as r:
            status, payload = r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        status, payload = e.code, json.loads(e.read() or b"{}")
    if expect is not None and status != expect:
        raise AssertionError(f"{method} {path} -> {status} (expected {expect}): {payload}")
    return status, payload


def login(email):
    _, tok = call("POST", "/auth/login", {"email": email, "password": PASSWORD}, expect=200)
    return tok["access_token"]


steps = []


def ok(label, cond, extra=""):
    steps.append((label, bool(cond), extra))
    print(("PASS " if cond else "FAIL ") + label + (f"  {extra}" if extra else ""))


# 0. Health (root path, not under /api/v1)
_, h = call("GET", "/health", base=ROOT)
ok("health returns ok", h.get("status") == "ok", str(h))

# 1. Login each role
client = login("sunset@bar.ph")
musician = login("luna@musika.ph")
musician2 = login("kiko@musika.ph")
recruiter = login("star@label.ph")
ok("3 roles log in", all([client, musician, recruiter]))

# 2. Public board
_, board = call("GET", "/gigs?status=open&limit=5")
ok("public gig board returns items", board["total"] >= 1, f"total={board['total']}")

# 3. Client posts a gig
_, gig = call("POST", "/gigs", {
    "title": "ACCEPTANCE Friday Acoustic", "genre_needed": "Acoustic",
    "location": "Makati", "date": "2026-12-05", "budget": "6000",
    "description": "Two-hour set for the acceptance check.",
}, token=client, expect=201)
ok("client posts gig", gig["status"] == "open", gig["id"])

# 4. Musician applies
_, app1 = call("POST", f"/gigs/{gig['id']}/applications",
               {"message": "Available Friday", "demo_link": "https://youtube.com/@demo"},
               token=musician, expect=201)
ok("musician applies", app1["status"] == "pending")

# duplicate apply is blocked
s, dup = call("POST", f"/gigs/{gig['id']}/applications", {"message": "again"}, token=musician)
ok("duplicate apply blocked (409)", s == 409, str(dup.get("code")))

# 5. Second musician applies, then owner accepts the first
call("POST", f"/gigs/{gig['id']}/applications", {"message": "Me too"}, token=musician2, expect=201)
_, accepted = call("POST", f"/applications/{app1['id']}/accept", token=client, expect=200)
ok("owner accepts application", accepted["status"] == "accepted")

_, gig_after = call("GET", f"/gigs/{gig['id']}")
ok("accept auto-books the gig", gig_after["status"] == "booked", gig_after["status"])

_, apps = call("GET", f"/gigs/{gig['id']}/applications", token=client)
others = [a for a in apps["items"] if a["id"] != app1["id"]]
ok("other applicants auto-rejected", all(a["status"] == "rejected" for a in others),
   str([a["status"] for a in others]))

# 6. Complete + review both ways
call("POST", f"/gigs/{gig['id']}/complete", token=client, expect=200)
_, r1 = call("POST", f"/gigs/{gig['id']}/reviews", {"rating": 5, "comment": "Great session"},
             token=client, expect=201)
_, r2 = call("POST", f"/gigs/{gig['id']}/reviews", {"rating": 4, "comment": "Easy to work with"},
             token=musician, expect=201)
ok("both sides can review a completed gig", r1["rating"] == 5 and r2["rating"] == 4)

# rating shows on musician profile
_, prof = call("GET", f"/musicians/{app1['musician_id']}")
ok("musician rating updated", prof["review_count"] >= 1 and prof["average_rating"] is not None,
   f"avg={prof['average_rating']} n={prof['review_count']}")

# 7. Recruiter invite flow (marco has no pending invite from star@label.ph in the seed)
marco = login("marco@musika.ph")
_, marco_profile = call("GET", "/musicians?q=Marco")
marco_id = marco_profile["items"][0]["id"]
_, inv = call("POST", "/invites", {"musician_id": marco_id, "message": "Join the showcase"},
               token=recruiter, expect=201)
ok("recruiter sends invite", inv["status"] == "sent")
s, dup_inv = call("POST", "/invites", {"musician_id": marco_id, "message": "again"}, token=recruiter)
ok("duplicate pending invite blocked (409)", s == 409, str(dup_inv.get("code")))
_, inv_acc = call("POST", f"/invites/{inv['id']}/accept", token=marco, expect=200)
ok("musician accepts invite", inv_acc["status"] == "accepted")

# 8. Permission walls
s, _ = call("GET", f"/gigs/{gig['id']}/applications", token=musician)
ok("non-owner cannot see applicants (403)", s == 403, str(s))
s, _ = call("POST", "/gigs", {"title": "x"}, token=musician)
ok("musician cannot post gigs (403)", s == 403, str(s))
s, _ = call("GET", "/dashboard")
ok("anonymous dashboard blocked (401)", s == 401, str(s))

# 9. Dashboards per role
for label, tok in (("musician", musician), ("client", client), ("recruiter", recruiter)):
    _, d = call("GET", "/dashboard", token=tok)
    ok(f"{label} dashboard loads", d.get("role") == label, str(d.get("role")))

# 10. Withdraw flow on a fresh gig
_, g2 = call("POST", "/gigs", {"title": "ACCEPTANCE Withdraw Gig", "budget": "3000"}, token=client, expect=201)
_, a2 = call("POST", f"/gigs/{g2['id']}/applications", {"message": "maybe"}, token=musician2, expect=201)
_, wd = call("POST", f"/applications/{a2['id']}/withdraw", token=musician2, expect=200)
ok("musician withdraws application", wd["status"] == "withdrawn")

# cleanup: cancel the acceptance gig
call("POST", f"/gigs/{gig['id']}/cancel", token=client)

failed = [s for s in steps if not s[1]]
print("\n" + "=" * 60)
print(f"ACCEPTANCE: {len(steps) - len(failed)}/{len(steps)} passed")
if failed:
    print("FAILED:", [f[0] for f in failed])
else:
    print("ALL ACCEPTANCE CHECKS PASSED")

