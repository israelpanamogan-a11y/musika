"""Audit every endpoint the web UI uses, straight from the live API.

The browser check proves the screens mount; this proves the data behind each
screen is real and correct. It logs in as each role and calls the exact
endpoints the UI calls, reporting status, row counts and a sanity value.
"""
import json
import urllib.error
import urllib.request
import uuid

BASE = "http://127.0.0.1:8001/api/v1"
PASSWORD = "password123"

# A 1x1 PNG, used for the profile photo checks.
PNG = bytes.fromhex(
    "89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4"
    "890000000a49444154789c6300010000050001"
    "0d0a2db40000000049454e44ae426082"
)


def call(method, path, body=None, token=None):
    req = urllib.request.Request(
        BASE + path,
        data=json.dumps(body).encode() if body is not None else None,
        method=method,
    )
    req.add_header("Content-Type", "application/json")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}")
    except Exception as e:
        return 0, {"error": str(e)}


def call_multipart(path, raw, filename, token=None):
    """POST a file as multipart/form-data, the way the browser does."""
    boundary = "----musikaaudit" + uuid.uuid4().hex
    payload = (
        f'--{boundary}\r\nContent-Disposition: form-data; name="file"; '
        f'filename="{filename}"\r\nContent-Type: application/octet-stream\r\n\r\n'.encode()
        + raw
        + f"\r\n--{boundary}--\r\n".encode()
    )
    req = urllib.request.Request(BASE + path, data=payload, method="POST")
    req.add_header("Content-Type", f"multipart/form-data; boundary={boundary}")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    try:
        with urllib.request.urlopen(req, timeout=15) as r:
            return r.status, json.loads(r.read() or b"{}")
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read() or b"{}")
    except Exception as e:
        return 0, {"error": str(e)}


def login(email):
    s, b = call("POST", "/auth/login", {"email": email, "password": PASSWORD})
    return b.get("access_token")


results = []


def check(label, expected_status, status, body, sanity=None):
    ok = status == expected_status and (sanity is None or sanity(body))
    detail = f"HTTP {status}"
    if isinstance(body, dict):
        if "total" in body:
            detail += f", total={body['total']}"
        elif "items" in body:
            detail += f", items={len(body['items'])}"
        if "role" in body:
            detail += f", role={body['role']}"
    results.append((label, ok, detail))
    print(("PASS " if ok else "FAIL ") + f"{label:<46} {detail}")


mus = login("luna@musika.ph")
cli = login("sunset@bar.ph")
rec = login("star@label.ph")

# --- public surfaces -------------------------------------------------------
s, b = call("GET", "/gigs?status=open&limit=3&sort=date")
check("Gig board (public)", 200, s, b, lambda x: x["total"] >= 1)

s, b = call("GET", "/musicians?limit=8")
check("Musician directory (public)", 200, s, b, lambda x: x["total"] >= 8)

s, b = call("GET", "/gigs?q=acoustic&limit=5")
check("Gig board search + filters", 200, s, b, lambda x: x["total"] >= 1)

s, b = call("GET", "/musicians?q=a&max_rate=5000&limit=5")
check("Musician directory search + rate filter", 200, s, b, lambda x: x["total"] >= 1)

# --- musician surfaces -----------------------------------------------------
s, b = call("GET", "/profile/me", token=mus)
check("My profile (musician)", 200, s, b, lambda x: "genres" in x and "rate_min" in x)

s, b = call("PUT", "/profile/me", {"genres": ["Acoustic", "Pop"], "bio": "audit", "rate_min": "3200"}, token=mus)
check("Edit my profile", 200, s, b, lambda x: x["genres"] == ["Acoustic", "Pop"])

s, b = call("GET", "/applications/mine", token=mus)
check("My applications", 200, s, b, lambda x: x["total"] >= 1)

s, b = call("GET", "/invites/mine", token=mus)
check("Invites (received)", 200, s, b, lambda x: x["total"] >= 1)

s, b = call("GET", "/dashboard", token=mus)
check("Dashboard (musician)", 200, s, b, lambda x: x["role"] == "musician")

# --- client surfaces -------------------------------------------------------
s, b = call("POST", "/gigs", {"title": "AUDIT gig", "genre_needed": "Acoustic",
                               "location": "Makati", "budget": "5000"}, token=cli)
check("Post a gig (client)", 201, s, b)
audit_gig = b.get("id")

s, b = call("GET", f"/gigs/{audit_gig}")
check("Gig detail", 200, s, b, lambda x: x["title"] == "AUDIT gig")

s, b = call("PUT", f"/gigs/{audit_gig}", {"title": "AUDIT gig edited"}, token=cli)
check("Edit my gig", 200, s, b, lambda x: x["title"] == "AUDIT gig edited")

s, b = call("GET", "/dashboard", token=cli)
check("Dashboard (client)", 200, s, b, lambda x: x["role"] == "client")

# --- recruiter surfaces ----------------------------------------------------
s, b = call("GET", "/dashboard", token=rec)
check("Dashboard (recruiter)", 200, s, b, lambda x: x["role"] == "recruiter")

s, b = call("GET", "/invites/mine", token=rec)
check("Invites (sent)", 200, s, b)

# --- profile photos ---------------------------------------------------------
s, b = call_multipart("/profile/photo", PNG, "me.png", token=mus)
check("Upload a profile photo", 200, s, b, lambda x: x.get("photo_url", "").startswith("/uploads/photos/"))
photo_url = b.get("photo_url")

s, b = call("GET", "/profile/me", token=mus)
check("  photo shows on the profile", 200, s, b, lambda x: x.get("photo_url") == photo_url)

s, b = call("GET", "/musicians?limit=20")
check("  photo shows in the directory", 200, s, b,
      lambda x: any(m.get("photo_url") == photo_url for m in x["items"]))

s, b = call_multipart("/profile/photo", b"this is not an image", "fake.png", token=mus)
check("Guard: a text file is refused", 415, s, b)

s, b = call("DELETE", "/profile/photo", token=mus)
check("Remove the profile photo", 200, s, b, lambda x: x.get("photo_url") is None)

# The venue's photo rides along with their gigs.
s, b = call_multipart("/profile/photo", PNG, "venue.png", token=cli)
venue_photo = b.get("photo_url")
check("A client uploads a photo too", 200, s, b, lambda x: bool(x.get("photo_url")))

s, b = call("GET", "/gigs?status=open&limit=20")
check("  the venue photo shows on their gig", 200, s, b,
      lambda x: any(g.get("client_photo_url") == venue_photo for g in x["items"]))

s, b = call("DELETE", "/profile/photo", token=cli)
check("Remove the client's photo", 200, s, b, lambda x: x.get("photo_url") is None)

# --- the full loop on a fresh gig ------------------------------------------
s, gig2 = call("POST", "/gigs", {"title": "AUDIT loop gig", "genre_needed": "Jazz",
                                  "location": "Cebu", "budget": "9000"}, token=cli)
s, app1 = call("POST", f"/gigs/{gig2['id']}/applications", {"message": "I can play"}, token=mus)
check("Musician applies to a gig", 201, s, app1)

s, b = call("GET", f"/gigs/{gig2['id']}/applications", token=cli)
check("Client sees applicants", 200, s, b, lambda x: x["total"] == 1)

s, b = call("POST", f"/applications/{app1['id']}/accept", token=cli)
check("Client accepts -> gig booked", 200, s, b, lambda x: x["status"] == "accepted")

s, b = call("GET", f"/gigs/{gig2['id']}")
check("  gig is now booked", 200, s, b, lambda x: x["status"] == "booked")

s, b = call("POST", f"/gigs/{gig2['id']}/complete", token=cli)
check("Client completes the gig", 200, s, b, lambda x: x["status"] == "completed")

s, b = call("POST", f"/gigs/{gig2['id']}/reviews", {"rating": 5, "comment": "Great"}, token=cli)
check("Client reviews the musician", 201, s, b)

s, b = call("POST", f"/gigs/{gig2['id']}/reviews", {"rating": 4, "comment": "Easy"}, token=mus)
check("Musician reviews the client", 201, s, b)

s, b = call("GET", f"/musicians/{app1['musician_id']}")
check("  musician rating updated", 200, s, b, lambda x: x["average_rating"] is not None)

s, b = call("POST", f"/gigs/{gig2['id']}/cancel", token=cli)
check("Cancel a completed gig is refused", 409, s, b)

# --- guards the UI relies on ----------------------------------------------
s, b = call("POST", "/gigs", {"title": "musician cannot post"}, token=mus)
check("Guard: musician cannot post a gig", 403, s, b)

s, b = call("GET", "/dashboard")
check("Guard: anonymous dashboard refused", 401, s, b)

s, b = call("POST", f"/gigs/{audit_gig}/applications", {"message": "x"}, token=cli)
check("Guard: client cannot apply", 403, s, b)

s, b = call("GET", f"/gigs/{audit_gig}/applications", token=mus)
check("Guard: non-owner cannot see applicants", 403, s, b)

s, b = call("POST", f"/applications/{app1['id']}/withdraw", token=mus)
check("Guard: cannot withdraw a settled application", 409, s, b)

print()
failed = [r for r in results if not r[1]]
print(f"{len(results) - len(failed)}/{len(results)} checks passed")
if failed:
    print("FAILED:", [f[0] for f in failed])
