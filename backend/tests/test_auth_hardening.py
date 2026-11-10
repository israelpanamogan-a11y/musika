"""Phase 6 auth hardening: revocable sessions + password reset."""
import pytest

SIGNUP = {
    "role": "musician",
    "name": "Reset Tester",
    "email": "reset@test.ph",
    "password": "password123",
    "location": "Manila",
}


class FakeSender:
    """Captures the email instead of sending it."""

    def __init__(self) -> None:
        self.sent: list[dict] = []

    def send(self, to, subject, body):
        self.sent.append({"to": to, "subject": subject, "body": body})
        return True


@pytest.fixture
def mail(monkeypatch):
    sender = FakeSender()
    monkeypatch.setattr("app.core.password_reset.get_email_sender", lambda: sender)
    return sender


def _token_from_body(body: str) -> str:
    return body.split("token=")[1].split()[0]


async def _signup(api, email="reset@test.ph", password="password123"):
    r = await api.client.post(
        "/api/v1/auth/signup", json={**SIGNUP, "email": email, "password": password}
    )
    assert r.status_code == 201, r.text
    return r.json()


async def _login(api, email="reset@test.ph", password="password123"):
    r = await api.client.post(
        "/api/v1/auth/login", json={"email": email, "password": password}
    )
    assert r.status_code == 200, r.text
    return r.json()


async def test_refresh_token_carries_version_and_works(api):
    await _signup(api)
    pair = await _login(api)
    r = await api.client.post(
        "/api/v1/auth/refresh", json={"refresh_token": pair["refresh_token"]}
    )
    assert r.status_code == 200, r.text
    assert r.json()["access_token"]


async def test_logout_revokes_all_refresh_tokens(api):
    await _signup(api)
    pair = await _login(api)

    out = await api.client.post(
        "/api/v1/auth/logout", json={"refresh_token": pair["refresh_token"]}
    )
    assert out.status_code == 200, out.text

    # The old refresh token must no longer work.
    r = await api.client.post(
        "/api/v1/auth/refresh", json={"refresh_token": pair["refresh_token"]}
    )
    assert r.status_code == 401
    assert r.json()["code"] == "invalid_token"


async def test_logout_is_idempotent(api):
    await _signup(api)
    pair = await _login(api)
    await api.client.post("/api/v1/auth/logout", json={"refresh_token": pair["refresh_token"]})
    again = await api.client.post(
        "/api/v1/auth/logout", json={"refresh_token": pair["refresh_token"]}
    )
    assert again.status_code == 200


async def test_logout_requires_a_token(api):
    r = await api.client.post("/api/v1/auth/logout", json={"refresh_token": "x"})
    assert r.status_code == 422


async def test_forgot_password_never_reveals_account_existence(api, mail):
    await _signup(api)
    known = await api.client.post(
        "/api/v1/auth/forgot-password", json={"email": "reset@test.ph"}
    )
    assert known.status_code == 202, known.text
    unknown = await api.client.post(
        "/api/v1/auth/forgot-password", json={"email": "nobody@test.ph"}
    )
    assert unknown.status_code == 202
    assert known.json()["detail"] == unknown.json()["detail"]
    # Only the real account triggered an email.
    assert len(mail.sent) == 1
    assert mail.sent[0]["to"] == "reset@test.ph"


async def test_password_reset_flow(api, mail):
    await _signup(api)
    r = await api.client.post("/api/v1/auth/forgot-password", json={"email": "reset@test.ph"})
    assert r.status_code == 202, r.text
    assert len(mail.sent) == 1

    token = _token_from_body(mail.sent[0]["body"])

    # Old password works, new one is set, and we get a fresh session.
    reset = await api.client.post(
        "/api/v1/auth/reset-password", json={"token": token, "password": "newpassword123"}
    )
    assert reset.status_code == 200, reset.text
    assert reset.json()["access_token"]

    old = await api.client.post(
        "/api/v1/auth/login", json={"email": "reset@test.ph", "password": "password123"}
    )
    assert old.status_code == 401

    new = await api.client.post(
        "/api/v1/auth/login", json={"email": "reset@test.ph", "password": "newpassword123"}
    )
    assert new.status_code == 200


async def test_reset_token_is_single_use(api, mail):
    await _signup(api)
    await api.client.post("/api/v1/auth/forgot-password", json={"email": "reset@test.ph"})
    token = _token_from_body(mail.sent[0]["body"])

    first = await api.client.post(
        "/api/v1/auth/reset-password", json={"token": token, "password": "newpassword123"}
    )
    assert first.status_code == 200

    second = await api.client.post(
        "/api/v1/auth/reset-password", json={"token": token, "password": "another12345"}
    )
    assert second.status_code == 400
    assert second.json()["code"] == "invalid_token"


async def test_new_request_invalidates_previous_token(api, mail):
    await _signup(api)
    await api.client.post("/api/v1/auth/forgot-password", json={"email": "reset@test.ph"})
    first_token = _token_from_body(mail.sent[0]["body"])

    await api.client.post("/api/v1/auth/forgot-password", json={"email": "reset@test.ph"})
    second_token = _token_from_body(mail.sent[1]["body"])
    assert first_token != second_token

    stale = await api.client.post(
        "/api/v1/auth/reset-password", json={"token": first_token, "password": "newpassword123"}
    )
    assert stale.status_code == 400

    fresh = await api.client.post(
        "/api/v1/auth/reset-password", json={"token": second_token, "password": "newpassword123"}
    )
    assert fresh.status_code == 200


async def test_reset_password_revokes_existing_sessions(api, mail):
    await _signup(api)
    pair = await _login(api)

    await api.client.post("/api/v1/auth/forgot-password", json={"email": "reset@test.ph"})
    token = _token_from_body(mail.sent[0]["body"])
    await api.client.post(
        "/api/v1/auth/reset-password", json={"token": token, "password": "newpassword123"}
    )

    # The refresh token issued before the reset must be dead.
    r = await api.client.post(
        "/api/v1/auth/refresh", json={"refresh_token": pair["refresh_token"]}
    )
    assert r.status_code == 401


async def test_reset_password_rejects_short_password(api, mail):
    await _signup(api)
    await api.client.post("/api/v1/auth/forgot-password", json={"email": "reset@test.ph"})
    token = _token_from_body(mail.sent[0]["body"])
    r = await api.client.post(
        "/api/v1/auth/reset-password", json={"token": token, "password": "short"}
    )
    assert r.status_code == 422


async def test_reset_password_rejects_unknown_token(api, mail):
    r = await api.client.post(
        "/api/v1/auth/reset-password",
        json={"token": "totally-invalid-token", "password": "newpassword123"},
    )
    assert r.status_code == 400
    assert r.json()["code"] == "invalid_token"


async def test_stored_reset_token_is_hashed(api, mail):
    """The raw token must never be persisted — only its SHA-256 hash."""
    from sqlalchemy import select

    from app.models import PasswordResetToken

    await _signup(api)
    await api.client.post("/api/v1/auth/forgot-password", json={"email": "reset@test.ph"})
    raw = _token_from_body(mail.sent[0]["body"])

    async with api.session_factory() as db:
        rows = (await db.execute(select(PasswordResetToken))).scalars().all()
    assert len(rows) == 1
    assert rows[0].token_hash != raw
    assert len(rows[0].token_hash) == 64  # sha256 hex
    assert raw not in rows[0].token_hash
