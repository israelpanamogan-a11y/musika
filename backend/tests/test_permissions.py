async def _signup(api, email, role="musician", name="Test Musician", location="Manila"):
    r = await api.client.post("/api/v1/auth/signup", json={"role": role, "name": name, "email": email, "password": "password123", "location": location})
    assert r.status_code == 201, r.text
    return r.json()


async def _login(api, email):
    r = await api.client.post("/api/v1/auth/login", json={"email": email, "password": "password123"})
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


async def test_reject_forbidden_for_non_owner(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "c2@test.ph", role="client", name="Other")
    await _signup(api, "m@test.ph")
    ctoken = await _login(api, "c@test.ph")
    c2 = await _login(api, "c2@test.ph")
    mtoken = await _login(api, "m@test.ph")
    gig = (await api.client.post("/api/v1/gigs", json={"title": "Gig", "budget": "4000"}, headers={"Authorization": f"Bearer {ctoken}"})).json()
    app = (await api.client.post(f"/api/v1/gigs/{gig['id']}/applications", json={"message": "Hi"}, headers={"Authorization": f"Bearer {mtoken}"})).json()
    f = await api.client.post(f"/api/v1/applications/{app['id']}/reject", headers={"Authorization": f"Bearer {c2}"})
    assert f.status_code == 403


async def test_decline_forbidden_for_wrong_musician(api):
    await _signup(api, "rec@test.ph", role="recruiter", name="Label")
    await _signup(api, "m@test.ph")
    await _signup(api, "m2@test.ph")
    rec_token = await _login(api, "rec@test.ph")
    m2_token = await _login(api, "m2@test.ph")
    lst = await api.client.get("/api/v1/musicians")
    mm = [u for u in lst.json()["items"] if u["email"] == "m@test.ph"][0]
    inv = (await api.client.post("/api/v1/invites", json={"musician_id": mm["id"], "message": "Hi"}, headers={"Authorization": f"Bearer {rec_token}"})).json()
    f = await api.client.post(f"/api/v1/invites/{inv['id']}/decline", headers={"Authorization": f"Bearer {m2_token}"})
    assert f.status_code == 403
