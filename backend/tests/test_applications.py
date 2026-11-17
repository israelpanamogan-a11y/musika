async def _signup(api, email, role="musician", name="Test Musician", location="Manila"):
    r = await api.client.post("/api/v1/auth/signup", json={"role": role, "name": name, "email": email, "password": "password123", "location": location})
    assert r.status_code == 201, r.text
    return r.json()


async def _login(api, email):
    r = await api.client.post("/api/v1/auth/login", json={"email": email, "password": "password123"})
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


async def _make_gig(api, token, title="Friday Acoustic"):
    r = await api.client.post("/api/v1/gigs", json={"title": title, "genre_needed": "Acoustic", "location": "Makati", "date": "2026-11-20", "budget": "5000", "description": "Set"}, headers={"Authorization": f"Bearer {token}"})
    assert r.status_code == 201, r.text
    return r.json()


async def _apply(api, gig_id, token, message="Hi"):
    return await api.client.post(f"/api/v1/gigs/{gig_id}/applications", json={"message": message}, headers={"Authorization": f"Bearer {token}"})


async def test_apply_happy_and_rules(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "m@test.ph")
    await _signup(api, "r@test.ph", role="recruiter", name="Label")
    ctoken = await _login(api, "c@test.ph")
    mtoken = await _login(api, "m@test.ph")
    rtoken = await _login(api, "r@test.ph")
    gig = await _make_gig(api, ctoken)

    ok = await _apply(api, gig["id"], mtoken, "Pick me")
    assert ok.status_code == 201, ok.text
    assert ok.json()["status"] == "pending"

    # duplicate application
    dup = await _apply(api, gig["id"], mtoken, "Again")
    assert dup.status_code == 409

    # non-musician cannot apply
    f = await _apply(api, gig["id"], ctoken, "Hi")
    assert f.status_code == 403

    # recruiter is not a musician, also 403
    f2 = await _apply(api, gig["id"], rtoken, "Hi")
    assert f2.status_code == 403

    # owner cannot apply to own gig (even if role allowed, gig owner check)
    # client posting gig tries to apply -> already 403 by role; create recruiter gig and attempt self-apply via musician path is role-blocked
    # instead verify non-open gig blocks apply:
    await api.client.post(f"/api/v1/gigs/{gig['id']}/cancel", headers={"Authorization": f"Bearer {ctoken}"})
    after_cancel = await _apply(api, gig["id"], await _login(api, "m@test.ph"), "late")
    # need fresh musician
    await _signup(api, "m2@test.ph")
    m2token = await _login(api, "m2@test.ph")
    after = await _apply(api, gig["id"], m2token, "late")
    assert after.status_code == 409


async def test_owner_sees_applicants_and_strangers_cannot(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "c2@test.ph", role="client", name="Other Bar")
    await _signup(api, "m@test.ph")
    ctoken = await _login(api, "c@test.ph")
    c2token = await _login(api, "c2@test.ph")
    mtoken = await _login(api, "m@test.ph")
    gig = await _make_gig(api, ctoken)
    await _apply(api, gig["id"], mtoken, "Hi")

    ok = await api.client.get(f"/api/v1/gigs/{gig['id']}/applications", headers={"Authorization": f"Bearer {ctoken}"})
    assert ok.status_code == 200, ok.text
    assert ok.json()["total"] == 1
    assert ok.json()["items"][0]["musician_name"] == "Test Musician"

    f = await api.client.get(f"/api/v1/gigs/{gig['id']}/applications", headers={"Authorization": f"Bearer {c2token}"})
    assert f.status_code == 403
    f2 = await api.client.get(f"/api/v1/gigs/{gig['id']}/applications", headers={"Authorization": f"Bearer {mtoken}"})
    assert f2.status_code == 403


async def test_my_applications_and_withdraw(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "m@test.ph")
    await _signup(api, "m2@test.ph")
    ctoken = await _login(api, "c@test.ph")
    mtoken = await _login(api, "m@test.ph")
    m2token = await _login(api, "m2@test.ph")
    gig = await _make_gig(api, ctoken)
    app = (await _apply(api, gig["id"], mtoken, "Hi")).json()

    mine = await api.client.get("/api/v1/applications/mine", headers={"Authorization": f"Bearer {mtoken}"})
    assert mine.status_code == 200, mine.text
    assert mine.json()["total"] == 1

    # withdraw requires applicant + pending
    wd = await api.client.post(f"/api/v1/applications/{app['id']}/withdraw", headers={"Authorization": f"Bearer {mtoken}"})
    assert wd.status_code == 200, wd.text
    assert wd.json()["status"] == "withdrawn"
    # withdraw again conflicts
    again = await api.client.post(f"/api/v1/applications/{app['id']}/withdraw", headers={"Authorization": f"Bearer {mtoken}"})
    assert again.status_code == 409

    # after withdrawing, the musician can apply again - the same application
    # is re-opened rather than a second one being created
    reapply = await _apply(api, gig["id"], mtoken, "Changed my mind")
    assert reapply.status_code == 201, reapply.text
    assert reapply.json()["status"] == "pending"
    assert reapply.json()["message"] == "Changed my mind"
    assert reapply.json()["id"] == app["id"]
    # and there is still only one application on the gig
    listed = await api.client.get(f"/api/v1/gigs/{gig['id']}/applications", headers={"Authorization": f"Bearer {ctoken}"})
    assert listed.status_code == 200
    assert listed.json()["total"] == 1

    # other musician cannot withdraw someone else's
    gig2 = await _make_gig(api, ctoken, "Gig 2")
    app2 = (await _apply(api, gig2["id"], mtoken, "Hi2")).json()
    f = await api.client.post(f"/api/v1/applications/{app2['id']}/withdraw", headers={"Authorization": f"Bearer {m2token}"})
    assert f.status_code == 403

    # client cannot access /mine
    fc = await api.client.get("/api/v1/applications/mine", headers={"Authorization": f"Bearer {ctoken}"})
    assert fc.status_code == 403


async def test_accept_transaction_books_and_rejects_others(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "m1@test.ph")
    await _signup(api, "m2@test.ph")
    ctoken = await _login(api, "c@test.ph")
    m1 = await _login(api, "m1@test.ph")
    m2 = await _login(api, "m2@test.ph")
    gig = await _make_gig(api, ctoken)
    a1 = (await _apply(api, gig["id"], m1, "One")).json()
    a2 = (await _apply(api, gig["id"], m2, "Two")).json()

    ok = await api.client.post(f"/api/v1/applications/{a1['id']}/accept", headers={"Authorization": f"Bearer {ctoken}"})
    assert ok.status_code == 200, ok.text
    assert ok.json()["status"] == "accepted"

    g = await api.client.get(f"/api/v1/gigs/{gig['id']}")
    assert g.json()["status"] == "booked"

    # other pending rejected
    lst = await api.client.get(f"/api/v1/gigs/{gig['id']}/applications", headers={"Authorization": f"Bearer {ctoken}"})
    by_id = {a["id"]: a for a in lst.json()["items"]}
    assert by_id[a2["id"]]["status"] == "rejected"

    # musician sees accepted
    mine = await api.client.get("/api/v1/applications/mine", headers={"Authorization": f"Bearer {m1}"})
    assert mine.json()["items"][0]["status"] == "accepted"


async def test_accept_double_accept_and_after_cancel(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "m1@test.ph")
    await _signup(api, "m2@test.ph")
    ctoken = await _login(api, "c@test.ph")
    m1 = await _login(api, "m1@test.ph")
    m2 = await _login(api, "m2@test.ph")

    # double accept: first accept books gig, second (now rejected) accept should 409
    gig = await _make_gig(api, ctoken)
    a1 = (await _apply(api, gig["id"], m1, "One")).json()
    a2 = (await _apply(api, gig["id"], m2, "Two")).json()
    await api.client.post(f"/api/v1/applications/{a1['id']}/accept", headers={"Authorization": f"Bearer {ctoken}"})
    second = await api.client.post(f"/api/v1/applications/{a2['id']}/accept", headers={"Authorization": f"Bearer {ctoken}"})
    assert second.status_code == 409

    # accept after cancel: cancel rejects pendings, so accept should fail
    gig2 = await _make_gig(api, ctoken, "Gig Cancelled")
    a3 = (await _apply(api, gig2["id"], m1, "Late")).json()
    await api.client.post(f"/api/v1/gigs/{gig2['id']}/cancel", headers={"Authorization": f"Bearer {ctoken}"})
    after = await api.client.post(f"/api/v1/applications/{a3['id']}/accept", headers={"Authorization": f"Bearer {ctoken}"})
    assert after.status_code == 409


async def test_accept_forbidden_for_non_owner(api):
    await _signup(api, "c@test.ph", role="client", name="Bar")
    await _signup(api, "c2@test.ph", role="client", name="Other")
    await _signup(api, "m@test.ph")
    ctoken = await _login(api, "c@test.ph")
    c2 = await _login(api, "c2@test.ph")
    mtoken = await _login(api, "m@test.ph")
    gig = await _make_gig(api, ctoken)
    app = (await _apply(api, gig["id"], mtoken, "Hi")).json()
    f = await api.client.post(f"/api/v1/applications/{app['id']}/accept", headers={"Authorization": f"Bearer {c2}"})
    assert f.status_code == 403
    # reject happy path
    ok = await api.client.post(f"/api/v1/applications/{app['id']}/reject", headers={"Authorization": f"Bearer {ctoken}"})
    assert ok.status_code == 200, ok.text
    assert ok.json()["status"] == "rejected"
    # reject again conflicts
    again = await api.client.post(f"/api/v1/applications/{app['id']}/reject", headers={"Authorization": f"Bearer {ctoken}"})
    assert again.status_code == 409
