import uuid

from sqlalchemy import select

from app.models import MusicianProfile

SIGNUP_MUSICIAN = {
    "role": "musician",
    "name": "Luna Test",
    "email": "luna@test.ph",
    "password": "password123",
    "location": "Manila",
}


async def test_signup_creates_user_and_musician_profile(api):
    response = await api.client.post("/api/v1/auth/signup", json=SIGNUP_MUSICIAN)
    assert response.status_code == 201, response.text
    body = response.json()
    assert body["role"] == "musician"
    assert body["email"] == "luna@test.ph"

    user_id = uuid.UUID(body["id"])
    async with api.session_factory() as db:
        profile = (
            await db.execute(
                select(MusicianProfile).where(MusicianProfile.user_id == user_id)
            )
        ).scalar_one_or_none()
    assert profile is not None


async def test_signup_rejects_duplicate_email(api):
    first = await api.client.post("/api/v1/auth/signup", json=SIGNUP_MUSICIAN)
    assert first.status_code == 201
    second = await api.client.post("/api/v1/auth/signup", json=SIGNUP_MUSICIAN)
    assert second.status_code == 409
    assert second.json()["code"] == "email_taken"


async def test_signup_rejects_short_password(api):
    response = await api.client.post(
        "/api/v1/auth/signup", json={**SIGNUP_MUSICIAN, "password": "short"}
    )
    assert response.status_code == 422
    assert response.json()["code"] == "validation_error"


async def test_signup_rejects_unknown_role(api):
    response = await api.client.post(
        "/api/v1/auth/signup", json={**SIGNUP_MUSICIAN, "role": "fan"}
    )
    assert response.status_code == 422


async def test_signup_client_role_creates_no_musician_profile(api):
    response = await api.client.post(
        "/api/v1/auth/signup",
        json={
            "role": "client",
            "name": "Test Bar",
            "email": "bar@test.ph",
            "password": "password123",
            "location": "Makati",
        },
    )
    assert response.status_code == 201
    async with api.session_factory() as db:
        profiles = (await db.execute(select(MusicianProfile))).scalars().all()
    assert profiles == []


async def test_login_rejects_wrong_password(api):
    await api.client.post("/api/v1/auth/signup", json=SIGNUP_MUSICIAN)
    response = await api.client.post(
        "/api/v1/auth/login",
        json={"email": "luna@test.ph", "password": "wrongpassword"},
    )
    assert response.status_code == 401
    assert response.json()["code"] == "invalid_credentials"


async def test_login_me_and_refresh_flow(api):
    signup = await api.client.post("/api/v1/auth/signup", json=SIGNUP_MUSICIAN)
    assert signup.status_code == 201
    user_id = signup.json()["id"]

    tokens = await api.client.post(
        "/api/v1/auth/login", json={"email": "luna@test.ph", "password": "password123"}
    )
    assert tokens.status_code == 200
    pair = tokens.json()
    assert pair["token_type"] == "bearer"
    assert pair["access_token"] and pair["refresh_token"]

    me = await api.client.get(
        "/api/v1/auth/me", headers={"Authorization": f"Bearer {pair['access_token']}"}
    )
    assert me.status_code == 200
    assert me.json()["id"] == user_id

    anonymous = await api.client.get("/api/v1/auth/me")
    assert anonymous.status_code == 401
    assert anonymous.json()["code"] == "not_authenticated"

    refreshed = await api.client.post(
        "/api/v1/auth/refresh", json={"refresh_token": pair["refresh_token"]}
    )
    assert refreshed.status_code == 200
    assert refreshed.json()["access_token"]

    wrong = await api.client.post(
        "/api/v1/auth/refresh", json={"refresh_token": pair["access_token"]}
    )
    assert wrong.status_code == 401
    assert wrong.json()["code"] == "invalid_token"
