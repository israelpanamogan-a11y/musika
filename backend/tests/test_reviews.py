async def _signup(api, email, role="musician", name="Test Musician", location="Manila"):
    r = await api.client.post("/api/v1/auth/signup", json={"role": role, "name": name, "email": email, "password": "password123", "location": location})
    assert r.status_code == 201, r.text
    return r.json()


async def _login(api, email):
    r = await api.client.post("/api/v1/auth/login", json={"email": email, "password": "password123"})
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


async def _completed_gig(api, client_token, musician_token):
    r = await api.client.post("/api/v1/gigs", json={"title": "EP Session", "genre_needed": "Producer", "location": "Cebu", "date": "2026-11-20", "budget": "8000", "description": "Session"}, headers={"Authorization": f"Bearer {client_token}"})
    assert r.status_code == 201, r.text
    gig = r.json()
    app = await api.client.post(f"/api/v1/gigs/{gig['id']}/applications", json={"message": "Go"}, headers={"Authorization": f"Bearer {musician_token}"})
    assert app.status_code == 201, app.text
    app = app.json()
    acc = await api.client.post(f"/api/v1/applications/{app['id']}/accept", headers={"Authorization": f"Bearer {client_token}"})
    assert acc.status_code == 200, acc.text
    comp = await api.client.post(f"/api/v1/gigs/{gig['id']}/complete", headers={"Authorization": f"Bearer {client_token}"})
    assert comp.status_code == 200, comp.text
    return gig


async def test_review_both_sides_and_rating_updates(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "m@test.ph")
    ctoken = await _login(api, "c@test.ph")
    mtoken = await _login(api, "m@test.ph")
    gig = await _completed_gig(api, ctoken, mtoken)

    # owner reviews musician
    r1 = await api.client.post(f"/api/v1/gigs/{gig['id']}/reviews", json={"rating": 5, "comment": "Great set"}, headers={"Authorization": f"Bearer {ctoken}"})
    assert r1.status_code == 201, r1.text
    assert r1.json()["rating"] == 5

    # musician reviews owner
    r2 = await api.client.post(f"/api/v1/gigs/{gig['id']}/reviews", json={"rating": 4, "comment": "Easy to work with"}, headers={"Authorization": f"Bearer {mtoken}"})
    assert r2.status_code == 201, r2.text

    # musician detail shows updated average
    lst = await api.client.get("/api/v1/musicians")
    mm = [u for u in lst.json()["items"] if u["email"] == "m@test.ph"][0]
    detail = await api.client.get(f"/api/v1/musicians/{mm['id']}")
    assert detail.json()["average_rating"] == 5.0
    assert detail.json()["review_count"] == 1
    assert len(detail.json()["reviews"]) == 1


async def test_review_rules(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "m@test.ph")
    await _signup(api, "m2@test.ph")
    ctoken = await _login(api, "c@test.ph")
    mtoken = await _login(api, "m@test.ph")
    m2token = await _login(api, "m2@test.ph")

    # open gig cannot be reviewed
    r = await api.client.post("/api/v1/gigs", json={"title": "Open Gig", "budget": "3000"}, headers={"Authorization": f"Bearer {ctoken}"})
    gig_open = r.json()
    f = await api.client.post(f"/api/v1/gigs/{gig_open['id']}/reviews", json={"rating": 5}, headers={"Authorization": f"Bearer {ctoken}"})
    assert f.status_code == 409

    # completed gig: unrelated user forbidden, duplicate forbidden
    gig = await _completed_gig(api, ctoken, mtoken)
    unf = await api.client.post(f"/api/v1/gigs/{gig['id']}/reviews", json={"rating": 5}, headers={"Authorization": f"Bearer {m2token}"})
    assert unf.status_code == 403

    ok = await api.client.post(f"/api/v1/gigs/{gig['id']}/reviews", json={"rating": 5, "comment": "Great"}, headers={"Authorization": f"Bearer {ctoken}"})
    assert ok.status_code == 201
    dup = await api.client.post(f"/api/v1/gigs/{gig['id']}/reviews", json={"rating": 4}, headers={"Authorization": f"Bearer {ctoken}"})
    assert dup.status_code == 409
