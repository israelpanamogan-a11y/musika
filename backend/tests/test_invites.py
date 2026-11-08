async def _signup(api, email, role="musician", name="Test Musician", location="Manila"):
    r = await api.client.post("/api/v1/auth/signup", json={"role": role, "name": name, "email": email, "password": "password123", "location": location})
    assert r.status_code == 201, r.text
    return r.json()


async def _login(api, email):
    r = await api.client.post("/api/v1/auth/login", json={"email": email, "password": "password123"})
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


async def test_invite_happy_and_rules(api):
    rec = await _signup(api, "rec@test.ph", role="recruiter", name="Label")
    mus = await _signup(api, "m@test.ph")
    rec_token = await _login(api, "rec@test.ph")
    mus_token = await _login(api, "m@test.ph")

    ok = await api.client.post("/api/v1/invites", json={"musician_id": mus["id"], "message": "Join us"}, headers={"Authorization": f"Bearer {rec_token}"})
    assert ok.status_code == 201, ok.text
    assert ok.json()["status"] == "sent"

    # duplicate pending
    dup = await api.client.post("/api/v1/invites", json={"musician_id": mus["id"], "message": "Again"}, headers={"Authorization": f"Bearer {rec_token}"})
    assert dup.status_code == 409

    # non-recruiter cannot invite
    f = await api.client.post("/api/v1/invites", json={"musician_id": mus["id"], "message": "x"}, headers={"Authorization": f"Bearer {mus_token}"})
    assert f.status_code == 403

    # cannot invite non-musician
    bad = await api.client.post("/api/v1/invites", json={"musician_id": rec["id"], "message": "x"}, headers={"Authorization": f"Bearer {rec_token}"})
    assert bad.status_code == 422

    # cannot invite self
    rec2 = await _signup(api, "rec2@test.ph", role="recruiter", name="L2")
    rec2_token = await _login(api, "rec2@test.ph")
    self_inv = await api.client.post("/api/v1/invites", json={"musician_id": rec2["id"], "message": "x"}, headers={"Authorization": f"Bearer {rec2_token}"})
    assert self_inv.status_code == 422


async def test_invites_mine_and_respond(api):
    await _signup(api, "rec@test.ph", role="recruiter", name="Label")
    await _signup(api, "m@test.ph")
    await _signup(api, "m2@test.ph")
    await _signup(api, "c@test.ph", role="client", name="Bar")
    rec_token = await _login(api, "rec@test.ph")
    mus_token = await _login(api, "m@test.ph")
    m2_token = await _login(api, "m2@test.ph")
    c_token = await _login(api, "c@test.ph")

    mus = (await api.client.get("/api/v1/auth/me", headers={"Authorization": f"Bearer {mus_token}"})).json()
    # use musician id from signup response by re-fetching via login? Instead list musicians
    lst = await api.client.get("/api/v1/musicians")
    mm = [u for u in lst.json()["items"] if u["email"] == "m@test.ph"][0]

    inv = (await api.client.post("/api/v1/invites", json={"musician_id": mm["id"], "message": "Hi"}, headers={"Authorization": f"Bearer {rec_token}"})).json()

    # musician sees received, recruiter sees sent, client blocked
    inbox = await api.client.get("/api/v1/invites/mine", headers={"Authorization": f"Bearer {mus_token}"})
    assert inbox.status_code == 200, inbox.text
    assert inbox.json()["total"] == 1
    sent = await api.client.get("/api/v1/invites/mine", headers={"Authorization": f"Bearer {rec_token}"})
    assert sent.json()["total"] == 1
    blocked = await api.client.get("/api/v1/invites/mine", headers={"Authorization": f"Bearer {c_token}"})
    assert blocked.status_code == 403

    # wrong musician cannot respond
    f = await api.client.post(f"/api/v1/invites/{inv['id']}/accept", headers={"Authorization": f"Bearer {m2_token}"})
    assert f.status_code == 403

    ok = await api.client.post(f"/api/v1/invites/{inv['id']}/accept", headers={"Authorization": f"Bearer {mus_token}"})
    assert ok.status_code == 200, ok.text
    assert ok.json()["status"] == "accepted"

    # already answered conflicts
    again = await api.client.post(f"/api/v1/invites/{inv['id']}/decline", headers={"Authorization": f"Bearer {mus_token}"})
    assert again.status_code == 409


async def test_invite_decline_happy(api):
    await _signup(api, "rec@test.ph", role="recruiter", name="Label")
    await _signup(api, "m@test.ph")
    rec_token = await _login(api, "rec@test.ph")
    mus_token = await _login(api, "m@test.ph")
    lst = await api.client.get("/api/v1/musicians")
    mm = [u for u in lst.json()["items"] if u["email"] == "m@test.ph"][0]
    inv = (await api.client.post("/api/v1/invites", json={"musician_id": mm["id"], "message": "Hi"}, headers={"Authorization": f"Bearer {rec_token}"})).json()
    ok = await api.client.post(f"/api/v1/invites/{inv['id']}/decline", headers={"Authorization": f"Bearer {mus_token}"})
    assert ok.status_code == 200, ok.text
    assert ok.json()["status"] == "declined"
    # re-invite allowed after decline
    again = await api.client.post("/api/v1/invites", json={"musician_id": mm["id"], "message": "Retry"}, headers={"Authorization": f"Bearer {rec_token}"})
    assert again.status_code == 201
