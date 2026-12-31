from __future__ import annotations

import smtplib
from dataclasses import dataclass
from datetime import datetime, timezone
from email.message import EmailMessage

import httpx

from app.core.config import get_settings
from app.core.logging import logger


@dataclass
class NotificationDispatchResult:
    channel: str
    provider_name: str
    delivery_status: str  # "simulated" | "sent" | "failed" | "skipped"
    is_simulated: bool
    provider_message: str
    sent_at: datetime | None = None


class NotificationService:
    """Configurable emergency notification dispatcher.

    Strictly distinguishes simulated deliveries from genuine external provider deliveries.
    Never reports a simulated or failed send as 'sent' or 'delivered'.
    """

    def __init__(self) -> None:
        self.settings = get_settings()

    async def notify_contact(
        self,
        *,
        event_id: str,
        user_name: str,
        contact_name: str,
        phone: str | None,
        email: str | None,
        channel: str,
        location_summary: str,
        share_url: str | None,
        is_simulated_event: bool,
    ) -> NotificationDispatchResult:
        provider = self.settings.NOTIFICATION_PROVIDER.lower().strip()
        message_body = (
            f"GuardX SOS Alert ({'SIMULATION' if is_simulated_event else 'ACTIVE'})\n"
            f"From: {user_name}\n"
            f"Event: {event_id}\n"
            f"Location: {location_summary}\n"
        )
        if share_url:
            message_body += f"Live location link (expires automatically): {share_url}\n"

        # Simulated events or simulated provider NEVER hit real external gateways
        if is_simulated_event or provider == "simulated":
            return NotificationDispatchResult(
                channel=channel,
                provider_name="simulated",
                delivery_status="simulated",
                is_simulated=True,
                provider_message=(
                    f"SIMULATED ONLY: No real {channel} sent to {contact_name}. "
                    "Configure NOTIFICATION_PROVIDER (webhook/smtp/twilio) for live dispatch."
                ),
                sent_at=None,
            )

        if provider == "webhook":
            return await self._send_webhook(
                event_id=event_id,
                contact_name=contact_name,
                phone=phone,
                email=email,
                channel=channel,
                message_body=message_body,
            )

        if provider == "smtp":
            return self._send_smtp(
                event_id=event_id,
                contact_name=contact_name,
                email=email,
                message_body=message_body,
            )

        if provider == "twilio":
            return await self._send_twilio(
                contact_name=contact_name,
                phone=phone,
                message_body=message_body,
            )

        return NotificationDispatchResult(
            channel=channel,
            provider_name=provider or "unknown",
            delivery_status="failed",
            is_simulated=False,
            provider_message=f"Unsupported NOTIFICATION_PROVIDER='{provider}'. Alert was NOT delivered.",
            sent_at=None,
        )

    async def _send_webhook(
        self,
        *,
        event_id: str,
        contact_name: str,
        phone: str | None,
        email: str | None,
        channel: str,
        message_body: str,
    ) -> NotificationDispatchResult:
        url = self.settings.ALERT_WEBHOOK_URL.strip()
        if not url:
            return NotificationDispatchResult(
                channel="webhook",
                provider_name="webhook",
                delivery_status="failed",
                is_simulated=False,
                provider_message="ALERT_WEBHOOK_URL is not configured. Notification NOT delivered.",
                sent_at=None,
            )
        headers = {"Content-Type": "application/json"}
        if self.settings.ALERT_WEBHOOK_SECRET:
            headers["X-GuardX-Webhook-Secret"] = self.settings.ALERT_WEBHOOK_SECRET
        try:
            async with httpx.AsyncClient(timeout=8.0) as client:
                resp = await client.post(
                    url,
                    json={
                        "event_id": event_id,
                        "recipient": contact_name,
                        "phone": phone,
                        "email": email,
                        "channel": channel,
                        "message": message_body,
                    },
                    headers=headers,
                )
            if 200 <= resp.status_code < 300:
                return NotificationDispatchResult(
                    channel="webhook",
                    provider_name="webhook",
                    delivery_status="sent",
                    is_simulated=False,
                    provider_message=f"Accepted by webhook (HTTP {resp.status_code}).",
                    sent_at=datetime.now(timezone.utc),
                )
            return NotificationDispatchResult(
                channel="webhook",
                provider_name="webhook",
                delivery_status="failed",
                is_simulated=False,
                provider_message=f"Webhook returned HTTP {resp.status_code}.",
                sent_at=None,
            )
        except Exception as exc:
            logger.error("Webhook notification failed: %s", exc)
            return NotificationDispatchResult(
                channel="webhook",
                provider_name="webhook",
                delivery_status="failed",
                is_simulated=False,
                provider_message=f"Webhook error: {exc}",
                sent_at=None,
            )

    def _send_smtp(
        self,
        *,
        event_id: str,
        contact_name: str,
        email: str | None,
        message_body: str,
    ) -> NotificationDispatchResult:
        if not email:
            return NotificationDispatchResult(
                channel="email",
                provider_name="smtp",
                delivery_status="skipped",
                is_simulated=False,
                provider_message=f"No email address saved for {contact_name}.",
                sent_at=None,
            )
        if not (self.settings.SMTP_HOST and self.settings.SMTP_FROM_EMAIL):
            return NotificationDispatchResult(
                channel="email",
                provider_name="smtp",
                delivery_status="failed",
                is_simulated=False,
                provider_message="SMTP_HOST/SMTP_FROM_EMAIL not configured. Email NOT delivered.",
                sent_at=None,
            )
        try:
            msg = EmailMessage()
            msg["Subject"] = f"[GuardX SOS] Emergency Alert {event_id}"
            msg["From"] = self.settings.SMTP_FROM_EMAIL
            msg["To"] = email
            msg.set_content(message_body)
            with smtplib.SMTP(self.settings.SMTP_HOST, self.settings.SMTP_PORT, timeout=8) as server:
                if self.settings.SMTP_USE_TLS:
                    server.starttls()
                if self.settings.SMTP_USERNAME and self.settings.SMTP_PASSWORD:
                    server.login(self.settings.SMTP_USERNAME, self.settings.SMTP_PASSWORD)
                server.send_message(msg)
            return NotificationDispatchResult(
                channel="email",
                provider_name="smtp",
                delivery_status="sent",
                is_simulated=False,
                provider_message=f"Email accepted by SMTP server for {email}.",
                sent_at=datetime.now(timezone.utc),
            )
        except Exception as exc:
            logger.error("SMTP notification failed: %s", exc)
            return NotificationDispatchResult(
                channel="email",
                provider_name="smtp",
                delivery_status="failed",
                is_simulated=False,
                provider_message=f"SMTP error: {exc}",
                sent_at=None,
            )

    async def _send_twilio(
        self,
        *,
        contact_name: str,
        phone: str | None,
        message_body: str,
    ) -> NotificationDispatchResult:
        if not phone:
            return NotificationDispatchResult(
                channel="sms",
                provider_name="twilio",
                delivery_status="skipped",
                is_simulated=False,
                provider_message=f"No phone number saved for {contact_name}.",
                sent_at=None,
            )
        sid = self.settings.TWILIO_ACCOUNT_SID.strip()
        token = self.settings.TWILIO_AUTH_TOKEN.strip()
        sender = self.settings.TWILIO_FROM_NUMBER.strip()
        if not (sid and token and sender):
            return NotificationDispatchResult(
                channel="sms",
                provider_name="twilio",
                delivery_status="failed",
                is_simulated=False,
                provider_message="Twilio credentials not configured. SMS NOT delivered.",
                sent_at=None,
            )
        url = f"https://api.twilio.com/2010-04-01/Accounts/{sid}/Messages.json"
        try:
            async with httpx.AsyncClient(timeout=8.0) as client:
                resp = await client.post(
                    url,
                    data={"From": sender, "To": phone, "Body": message_body[:1500]},
                    auth=(sid, token),
                )
            if 200 <= resp.status_code < 300:
                return NotificationDispatchResult(
                    channel="sms",
                    provider_name="twilio",
                    delivery_status="sent",
                    is_simulated=False,
                    provider_message=f"SMS queued by Twilio (HTTP {resp.status_code}).",
                    sent_at=datetime.now(timezone.utc),
                )
            return NotificationDispatchResult(
                channel="sms",
                provider_name="twilio",
                delivery_status="failed",
                is_simulated=False,
                provider_message=f"Twilio returned HTTP {resp.status_code}.",
                sent_at=None,
            )
        except Exception as exc:
            logger.error("Twilio notification failed: %s", exc)
            return NotificationDispatchResult(
                channel="sms",
                provider_name="twilio",
                delivery_status="failed",
                is_simulated=False,
                provider_message=f"Twilio error: {exc}",
                sent_at=None,
            )


notification_service = NotificationService()
