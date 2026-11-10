"""Phase 6 abuse guards: write-endpoint rate limiting."""
import uuid


async def _signup(api, email, role="client", name="Rate Tester"):
    r = await api.client.post(
        "/api/v1/auth/signup",
        json={"role": role, "name": name, "email": email, "password": "password123", "location": "Manila"},
    )
    assert r.status_code == 201, r.text
    return r.json()


async def _login(api, email):
    r = await api.client.post("/api/v1/auth/login", json={"email": email, "password": "password123"})
    assert r.status_code == 200, r.text
    return r.json()["access_token"]


async def test_post_gig_is_rate_limited(api):
    await _signup(api, "c@test.ph", role="client")
    token = await _login(api, "c@test.ph")
    headers = {"Authorization": f"Bearer {token}"}

    statuses = []
    for i in range(12):
        r = await api.client.post(
            "/api/v1/gigs",
            json={"title": f"Spam Gig {i}", "budget": "1000"},
            headers=headers,
        )
        statuses.append(r.status_code)

    assert 429 in statuses, f"expected a 429 within 12 posts, got {statuses}"
    # The first ones should have succeeded.
    assert statuses[0] == 201


async def test_write_rate_limit_is_per_user(api):
    """Two different users behind the same IP must not share a bucket."""
    await _signup(api, "c1@test.ph", role="client", name="Client One")
    await _signup(api, "c2@test.ph", role="client", name="Client Two")
    t1 = await _login(api, "c1@test.ph")
    t2 = await _login(api, "c2@test.ph")

    for i in range(11):
        await api.client.post(
            "/api/v1/gigs",
            json={"title": f"C1 Gig {i}", "budget": "1000"},
            headers={"Authorization": f"Bearer {t1}"},
        )

    # A second user is unaffected by the first hitting their limit.
    r = await api.client.post(
        "/api/v1/gigs",
        json={"title": "C2 Gig", "budget": "1000"},
        headers={"Authorization": f"Bearer {t2}"},
    )
    assert r.status_code == 201, r.text


async def test_application_rate_limit_trips(api):
    await _signup(api, "c@test.ph", role="client", name="Client")
    await _signup(api, "m@test.ph", role="musician", name="Musician")
    ctoken = await _login(api, "c@test.ph")
    mtoken = await _login(api, "m@test.ph")

    gig = (await api.client.post(
        "/api/v1/gigs", json={"title": "Popular Gig", "budget": "1000"},
        headers={"Authorization": f"Bearer {ctoken}"},
    )).json()

    statuses = []
    for i in range(25):
        r = await api.client.post(
            f"/api/v1/gigs/{gig['id']}/applications",
            json={"message": f"apply {i}"},
            headers={"Authorization": f"Bearer {mtoken}"},
        )
        statuses.append(r.status_code)
        if r.status_code == 409:
            # Duplicate application (already applied) — expected before the limit.
            continue

    assert 429 in statuses, f"expected a 429, got {statuses}"


async def test_rate_limit_error_shape(api):
    await _signup(api, "c@test.ph", role="client")
    token = await _login(api, "c@test.ph")
    headers = {"Authorization": f"Bearer {token}"}

    body = None
    for i in range(12):
        r = await api.client.post(
            "/api/v1/gigs", json={"title": f"Gig {i}", "budget": "1"}, headers=headers
        )
        if r.status_code == 429:
            body = r.json()
            break
    assert body is not None
    assert body["code"] == "rate_limited"
    assert "fast" in body["detail"].lower() or "too many" in body["detail"].lower()
