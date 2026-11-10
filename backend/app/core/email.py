"""Outbound email.

Phase 6: pluggable sender. Until a transactional provider is chosen, the
console sender prints the message (so password-reset links work locally and in
the pilot without any third-party account). Set EMAIL_PROVIDER + provider keys
to switch to a real provider — see docs/deploy.md.
"""
import logging

from app.core.config import settings

logger = logging.getLogger("musika.email")


class EmailSender:
    def send(self, to: str, subject: str, body: str) -> bool:
        raise NotImplementedError


class ConsoleEmailSender(EmailSender):
    """Default: log the email. Safe default — never sends to real inboxes."""

    def send(self, to: str, subject: str, body: str) -> bool:
        # Keep the log line ASCII-safe: container log handlers may use cp1252.
        logger.warning("EMAIL (console sender) to=%s subject=%s", to, subject)
        # Windows consoles default to cp1252 and mangle "—" / "·". Force UTF-8 so
        # reset links print cleanly.
        try:
            import sys

            if hasattr(sys.stdout, "reconfigure"):
                sys.stdout.reconfigure(encoding="utf-8", errors="replace")
        except Exception:
            pass
        print(
            f"\n{'=' * 70}\n[EMAIL] to: {to}\n[EMAIL] subject: {subject}\n{'-' * 70}\n{body}\n{'=' * 70}\n",
            # Flush explicitly: stdout is block-buffered when piped/Dockerized, which
            # would delay the reset link in the logs.
            flush=True,
        )
        return True


class ResendEmailSender(EmailSender):
    """Resend (https://resend.com) — set RESEND_API_KEY and EMAIL_FROM."""

    def __init__(self, api_key: str, from_email: str) -> None:
        self.api_key = api_key
        self.from_email = from_email

    def send(self, to: str, subject: str, body: str) -> bool:
        import urllib.request

        payload = {
            "from": self.from_email,
            "to": [to],
            "subject": subject,
            "text": body,
        }
        req = urllib.request.Request(
            "https://api.resend.com/emails",
            data=__import__("json").dumps(payload).encode(),
            method="POST",
        )
        req.add_header("Authorization", f"Bearer {self.api_key}")
        req.add_header("Content-Type", "application/json")
        try:
            with urllib.request.urlopen(req, timeout=15) as resp:
                return 200 <= resp.status < 300
        except Exception as exc:  # pragma: no cover - network dependent
            logger.error("Failed to send email to %s: %s", to, exc)
            return False


def get_email_sender() -> EmailSender:
    provider = (settings.email_provider or "console").strip().lower()
    if provider == "resend" and settings.resend_api_key:
        return ResendEmailSender(settings.resend_api_key, settings.email_from)
    return ConsoleEmailSender()
