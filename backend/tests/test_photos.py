"""Profile photo upload tests.

Covers the happy path plus every server-side rule that must hold no matter
what the client sends: wrong file type, a file that only pretends to be an
image, an oversized upload, a crafted filename, and another account trying
to touch someone else's photo.
"""
import io

# A 1x1 PNG (8-byte signature + IHDR chunk).
PNG_BYTES = bytes.fromhex(
    "89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4"
    "890000000a49444154789c6300010000050001"
    "0d0a2db40000000049454e44ae426082"
)

JPEG_BYTES = b"\xff\xd8\xff\xe0" + b"\x00" * 32 + b"\xff\xd9"


async def _signup(api, email, role="musician", name="Test Person", location="Manila"):
    r = await api.client.post(
        "/api/v1/auth/signup",
        json={
            "role": role,
            "name": name,
            "email": email,
            "password": "password123",
            "location": location,
        },
    )
    assert r.status_code == 201, r.text
    return r.json()


async def _login(api, email):
    r = await api.client.post(
        "/api/v1/auth/login", json={"email": email, "password": "password123"}
    )
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


def _auth(token):
    return {"Authorization": f"Bearer {token}"}


async def test_upload_photo_returns_url_and_persists(api):
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")

    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("me.png", PNG_BYTES, "image/png")},
        headers=_auth(token),
    )
    assert r.status_code == 200, r.text
    url = r.json()["photo_url"]
    assert url and url.startswith("/uploads/photos/"), url
    assert url.endswith(".png"), url

    # The column was written.
    r = await api.client.get("/api/v1/auth/me", headers=_auth(token))
    assert r.status_code == 200, r.text
    assert r.json()["photo_url"] == url


async def test_uploaded_photo_is_served_as_a_file(api):
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")
    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("me.png", PNG_BYTES, "image/png")},
        headers=_auth(token),
    )
    url = r.json()["photo_url"]

    r = await api.client.get(url)
    assert r.status_code == 200, r.text
    assert r.content == PNG_BYTES


async def test_photo_appears_in_the_musician_directory(api):
    await _signup(api, "m@test.ph", role="musician", name="Luna Moon")
    token = await _login(api, "m@test.ph")
    await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("me.png", PNG_BYTES, "image/png")},
        headers=_auth(token),
    )

    r = await api.client.get("/api/v1/musicians")
    assert r.status_code == 200, r.text
    item = next(i for i in r.json()["items"] if i["name"] == "Luna Moon")
    assert item["photo_url"] and item["photo_url"].startswith("/uploads/photos/")

    r = await api.client.get(f"/api/v1/musicians/{item['id']}")
    assert r.status_code == 200, r.text
    assert r.json()["photo_url"] == item["photo_url"]


async def test_upload_requires_authentication(api):
    r = await api.client.post(
        "/api/v1/profile/photo", files={"file": ("me.png", PNG_BYTES, "image/png")}
    )
    assert r.status_code == 401, r.text


async def test_rejects_a_file_that_is_not_really_an_image(api):
    """A .txt (or a script) renamed to .png must be refused."""
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")

    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("evil.png", b"<script>alert(1)</script>", "image/png")},
        headers=_auth(token),
    )
    assert r.status_code == 415, r.text
    assert r.json()["code"] == "unsupported_media_type"


async def test_rejects_a_declared_type_that_is_not_an_image(api):
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")

    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("me.pdf", b"%PDF-1.4", "application/pdf")},
        headers=_auth(token),
    )
    assert r.status_code == 415, r.text
    assert r.json()["code"] == "unsupported_media_type"


async def test_rejects_an_oversized_upload(api):
    """The limit is enforced on the bytes we read, not on the header."""
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")

    # 3 MB of PNG-signature padding — well past the 2 MB cap.
    payload = PNG_BYTES + b"\x00" * (3 * 1024 * 1024)
    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("big.png", payload, "image/png")},
        headers=_auth(token),
    )
    assert r.status_code == 413, r.text
    assert r.json()["code"] == "file_too_large"


async def test_rejects_an_empty_upload(api):
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")

    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("empty.png", b"", "image/png")},
        headers=_auth(token),
    )
    assert r.status_code == 400, r.text
    assert r.json()["code"] == "empty_file"


async def test_a_crafted_filename_cannot_escape_the_upload_folder(api):
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")

    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("../../../../etc/passwd.png", PNG_BYTES, "image/png")},
        headers=_auth(token),
    )
    assert r.status_code == 200, r.text
    url = r.json()["photo_url"]
    # The stored name is generated by the server; the client's name is gone.
    assert ".." not in url
    assert url.startswith("/uploads/photos/")


async def test_replacing_a_photo_removes_the_old_file(api):
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")

    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("one.png", PNG_BYTES, "image/png")},
        headers=_auth(token),
    )
    first = r.json()["photo_url"]
    assert (await api.client.get(first)).status_code == 200

    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("two.jpg", JPEG_BYTES, "image/jpeg")},
        headers=_auth(token),
    )
    second = r.json()["photo_url"]
    assert second != first

    # The old file is gone; the new one is served.
    assert (await api.client.get(first)).status_code == 404
    assert (await api.client.get(second)).status_code == 200


async def test_delete_removes_the_photo_and_clears_the_column(api):
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")
    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("me.png", PNG_BYTES, "image/png")},
        headers=_auth(token),
    )
    url = r.json()["photo_url"]

    r = await api.client.delete("/api/v1/profile/photo", headers=_auth(token))
    assert r.status_code == 200, r.text
    assert r.json()["photo_url"] is None

    assert (await api.client.get(url)).status_code == 404
    r = await api.client.get("/api/v1/auth/me", headers=_auth(token))
    assert r.json()["photo_url"] is None


async def test_delete_without_a_photo_is_harmless(api):
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")
    r = await api.client.delete("/api/v1/profile/photo", headers=_auth(token))
    assert r.status_code == 200, r.text
    assert r.json()["photo_url"] is None


async def test_one_user_cannot_see_or_change_another_users_photo(api):
    """There is no user id in the route, so a photo always belongs to the caller."""
    await _signup(api, "a@test.ph", name="Alice")
    await _signup(api, "b@test.ph", name="Bob")
    token_a = await _login(api, "a@test.ph")
    token_b = await _login(api, "b@test.ph")

    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("a.png", PNG_BYTES, "image/png")},
        headers=_auth(token_a),
    )
    url_a = r.json()["photo_url"]

    # Bob's own profile has no photo of his own...
    r = await api.client.get("/api/v1/auth/me", headers=_auth(token_b))
    assert r.json()["photo_url"] is None

    # ...and Bob cannot delete Alice's photo, because the route always
    # targets the signed-in user.
    r = await api.client.delete("/api/v1/profile/photo", headers=_auth(token_b))
    assert r.status_code == 200, r.text
    r = await api.client.get("/api/v1/auth/me", headers=_auth(token_a))
    assert r.json()["photo_url"] == url_a


async def test_every_role_can_upload_a_photo(api):
    for role, email in (
        ("musician", "m@test.ph"),
        ("client", "c@test.ph"),
        ("recruiter", "r@test.ph"),
    ):
        await _signup(api, email, role=role)
        token = await _login(api, email)
        r = await api.client.post(
            "/api/v1/profile/photo",
            files={"file": ("me.png", PNG_BYTES, "image/png")},
            headers=_auth(token),
        )
        assert r.status_code == 200, f"{role}: {r.text}"
        assert r.json()["photo_url"], role


async def test_the_venue_photo_appears_on_their_gigs(api):
    """A musician deciding whether to apply should see who the venue is."""
    await _signup(api, "c@test.ph", role="client", name="Sunset Bar")
    token = await _login(api, "c@test.ph")
    r = await api.client.post(
        "/api/v1/profile/photo",
        files={"file": ("venue.png", PNG_BYTES, "image/png")},
        headers=_auth(token),
    )
    photo_url = r.json()["photo_url"]

    r = await api.client.post(
        "/api/v1/gigs",
        json={
            "title": "Friday Acoustic",
            "genre_needed": "Acoustic",
            "location": "Makati",
            "budget": "5000",
        },
        headers=_auth(token),
    )
    assert r.status_code == 201, r.text

    r = await api.client.get("/api/v1/gigs")
    assert r.status_code == 200, r.text
    gig = next(g for g in r.json()["items"] if g["title"] == "Friday Acoustic")
    assert gig["client_name"] == "Sunset Bar"
    assert gig["client_photo_url"] == photo_url
