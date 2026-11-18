import uuid


async def _signup(api, email, role="musician", name="Test Musician", location="Manila"):
    r = await api.client.post("/api/v1/auth/signup", json={"role": role, "name": name, "email": email, "password": "password123", "location": location})
    assert r.status_code == 201, r.text
    return r.json()


async def _login(api, email):
    r = await api.client.post("/api/v1/auth/login", json={"email": email, "password": "password123"})
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


async def test_list_musicians_public(api):
    await _signup(api, "a@test.ph", name="Alpha")
    await _signup(api, "b@test.ph", name="Beta", location="Cebu")
    r = await api.client.get("/api/v1/musicians")
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["total"] == 2
    assert body["limit"] == 20
    assert len(body["items"]) == 2
    assert body["items"][0]["name"] == "Alpha"


async def test_list_musicians_filters(api):
    await _signup(api, "a@test.ph", name="Alpha Singer")
    await _signup(api, "b@test.ph", name="Beta DJ", location="Cebu")
    token = await _login(api, "a@test.ph")
    # update profile with genres/availability
    upd = await api.client.put("/api/v1/profile/me", json={"genres": ["Acoustic"], "available": True, "rate_min": "3000", "bio": "acoustic folk singer"}, headers={"Authorization": f"Bearer {token}"})
    assert upd.status_code == 200, upd.text
    btoken = await _login(api, "b@test.ph")
    upd2 = await api.client.put("/api/v1/profile/me", json={"genres": ["EDM"], "rate_min": "5000", "available": True, "bio": "club dj"}, headers={"Authorization": f"Bearer {btoken}"})
    assert upd2.status_code == 200, upd2.text

    r = await api.client.get("/api/v1/musicians", params={"q": "acoustic"})
    assert r.json()["total"] == 1
    r = await api.client.get("/api/v1/musicians", params={"genre": "acoustic"})
    assert r.json()["total"] == 1
    r = await api.client.get("/api/v1/musicians", params={"max_rate": "2000"})
    assert r.json()["total"] == 0
    r = await api.client.get("/api/v1/musicians", params={"available": "true", "location": "manila"})
    assert r.json()["total"] == 1
    r = await api.client.get("/api/v1/musicians", params={"limit": "1", "offset": "0"})
    assert r.json()["total"] == 2
    assert len(r.json()["items"]) == 1


async def test_get_musician_detail_public(api):
    user = await _signup(api, "a@test.ph", name="Alpha")
    r = await api.client.get(f"/api/v1/musicians/{user['id']}")
    assert r.status_code == 200, r.text
    assert r.json()["name"] == "Alpha"
    assert r.json()["reviews"] == []
    assert r.json()["average_rating"] is None


async def test_get_musician_404(api):
    r = await api.client.get(f"/api/v1/musicians/{uuid.uuid4()}")
    assert r.status_code == 404


async def test_profile_me_happy_and_venue(api):
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")
    r = await api.client.get("/api/v1/profile/me", headers={"Authorization": f"Bearer {token}"})
    assert r.status_code == 200, r.text
    assert r.json()["email"] == "m@test.ph"

    # A venue has a profile too: the reference design gives it a My profile
    # page with name, location and about.
    await _signup(api, "c@test.ph", role="client", name="Bar")
    ctoken = await _login(api, "c@test.ph")
    f = await api.client.get("/api/v1/profile/me", headers={"Authorization": f"Bearer {ctoken}"})
    assert f.status_code == 200, f.text
    assert f.json()["name"] == "Bar"
    assert f.json()["genres"] == []

    anon = await api.client.get("/api/v1/profile/me")
    assert anon.status_code == 401


async def test_profile_update_happy_and_venue(api):
    await _signup(api, "m@test.ph")
    token = await _login(api, "m@test.ph")
    r = await api.client.put("/api/v1/profile/me", json={"name": "New Name", "location": "Cebu", "genres": ["Pop", "R&B"], "bio": "Singer songwriter", "rate_min": "4500", "available": False, "demo_link": "https://youtu.be/x"}, headers={"Authorization": f"Bearer {token}"})
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["name"] == "New Name"
    assert body["location"] == "Cebu"
    assert body["genres"] == ["Pop", "R&B"]
    assert body["available"] is False
    assert body["demo_link"] == "https://youtu.be/x"

    # A venue edits its name, location and about, and cannot turn itself into
    # an artist by sending artist-only fields.
    await _signup(api, "c@test.ph", role="client", name="Bar")
    ctoken = await _login(api, "c@test.ph")
    f = await api.client.put(
        "/api/v1/profile/me",
        json={
            "name": "Cafe Lumen",
            "location": "Manila",
            "bio": "Live music every Friday.",
            "genres": ["EDM"],
            "rate_min": "9999",
            "available": False,
        },
        headers={"Authorization": f"Bearer {ctoken}"},
    )
    assert f.status_code == 200, f.text
    venue = f.json()
    assert venue["name"] == "Cafe Lumen"
    assert venue["bio"] == "Live music every Friday."
    # Artist-only fields were ignored.
    assert venue["genres"] == []
    assert venue["available"] is True
