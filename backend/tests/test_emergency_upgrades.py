from __future__ import annotations

import io
import uuid
from datetime import datetime, timezone

from fastapi.testclient import TestClient

from app.core.rate_limit import reset_rate_limits
from app.main import app


def _register_user(client: TestClient, label: str):
    email = f"{label}-{uuid.uuid4().hex[:8]}@example.com"
    r = client.post(
        "/api/v1/auth/register",
        json={"full_name": "Priya Sharma", "email": email, "password": "StrongPass123!", "phone": "+919876543210"},
    )
    assert r.status_code == 201, r.text
    return r.json()["access_token"], email


def test_phone_otp_request_honest_unconfigured():
    reset_rate_limits()
    with TestClient(app) as client:
        r = client.post("/api/v1/auth/otp/request", json={"phone": "+919876543210"})
        assert r.status_code == 200, r.text
        data = r.json()
        assert data["delivery_status"] == "provider_unconfigured"
        assert "code" not in data
        assert "otp" not in data


def test_password_recovery_honest_unconfigured():
    reset_rate_limits()
    with TestClient(app) as client:
        _token, email = _register_user(client, "recover")
        r = client.post("/api/v1/auth/recovery/request", json={"email": email})
        assert r.status_code == 200, r.text
        assert r.json()["delivery_status"] == "provider_unconfigured"
        assert "token" not in r.json()


def test_offline_sos_sync_and_sms_status():
    reset_rate_limits()
    with TestClient(app) as client:
        token, _ = _register_user(client, "offline")
        headers = {"Authorization": f"Bearer {token}"}

        r = client.post(
            "/api/v1/sos/sync-offline",
            headers=headers,
            json={
                "client_event_id": "offline-001",
                "mode": "offline_sms",
                "status": "active",
                "latitude": 12.9716,
                "longitude": 77.5946,
                "location_label": "MG Road, Bengaluru",
                "is_simulated": False,
                "triggered_at": datetime.now(timezone.utc).isoformat(),
                "sms_logs": [
                    {
                        "recipient_label": "Mom",
                        "phone": "+919876543211",
                        "delivery_status": "sent",
                        "message": "Dispatched via Android SmsManager",
                    }
                ],
            },
        )
        assert r.status_code == 201, r.text
        ev = r.json()
        assert ev["mode"] == "offline_sms"
        assert ev["latitude"] == 12.9716
        assert len(ev["notifications"]) == 1
        assert ev["notifications"][0]["provider_name"] == "android_native_sms"

        r2 = client.post(
            f"/api/v1/sos/{ev['id']}/sms-status",
            headers=headers,
            json=[{"recipient_label": "Dad", "phone": "+919876543212", "delivery_status": "failed", "message": "No signal"}],
        )
        assert r2.status_code == 200
        assert len(r2.json()["notifications"]) == 2


def test_video_evidence_upload_and_event_filter():
    reset_rate_limits()
    with TestClient(app) as client:
        token, _ = _register_user(client, "video")
        headers = {"Authorization": f"Bearer {token}"}

        sos = client.post("/api/v1/sos/activate", headers=headers, json={"mode": "standard", "is_simulated": True})
        assert sos.status_code == 201
        event_id = sos.json()["id"]

        up = client.post(
            "/api/v1/evidence/upload",
            headers=headers,
            data={"title": "Emergency Clip", "media_type": "video", "event_id": event_id},
            files={"file": ("clip.mp4", io.BytesIO(b"\x00\x00\x00\x18ftypmp42test"), "video/mp4")},
        )
        assert up.status_code == 201, up.text
        assert up.json()["is_encrypted"] is True
        assert up.json()["event_id"] == event_id

        filtered = client.get(f"/api/v1/evidence?event_id={event_id}", headers=headers)
        assert filtered.status_code == 200
        assert len(filtered.json()) == 1


def test_journey_metadata_and_weather_requires_location():
    reset_rate_limits()
    with TestClient(app) as client:
        token, _ = _register_user(client, "journey")
        headers = {"Authorization": f"Bearer {token}"}

        j = client.post(
            "/api/v1/journeys",
            headers=headers,
            json={
                "origin_label": "Home",
                "destination_label": "Metro Station",
                "latitude": 12.9716,
                "longitude": 77.5946,
                "expected_arrival_minutes": 25,
                "share_with_contacts": True,
                "battery_percent": 14,
            },
        )
        assert j.status_code == 201, j.text
        assert j.json()["destination_label"] == "Metro Station"
        assert j.json()["last_battery_percent"] == 14

        w = client.get("/api/v1/alerts/weather")
        assert w.status_code == 200
        assert w.json()["source"] == "location-required"
        assert w.json()["available"] is False


def test_rate_limiter_blocks_burst_otp_requests():
    reset_rate_limits()
    with TestClient(app) as client:
        statuses = [client.post("/api/v1/auth/otp/request", json={"phone": "+919876543210"}).status_code for _ in range(10)]
        assert 429 in statuses
