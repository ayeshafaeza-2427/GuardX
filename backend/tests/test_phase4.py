from __future__ import annotations

import asyncio
import uuid
from datetime import datetime, timedelta, timezone
from pathlib import Path

from fastapi.testclient import TestClient

from app.core.config import get_settings
from app.core.database import SessionLocal
from app.main import app
from app.models.entities import EvidenceRecord
from app.worker import run_worker_once


def _register(client: TestClient, label: str) -> tuple[dict, dict[str, str]]:
    email = f"{label}-{uuid.uuid4().hex[:8]}@guardx.test"
    res = client.post(
        "/api/v1/auth/register",
        json={"full_name": f"P4 {label}", "email": email, "password": "strongpassword123"},
    )
    assert res.status_code == 201
    data = res.json()
    return data, {"Authorization": f"Bearer {data['access_token']}"}


def test_security_headers_present():
    with TestClient(app) as client:
        res = client.get("/health")
        assert res.headers.get("X-Content-Type-Options") == "nosniff"
        assert res.headers.get("X-Frame-Options") == "DENY"


def test_evidence_encryption_at_rest_verified():
    with TestClient(app) as client:
        _d, hdr = _register(client, "enc")
        secret_payload = b"TOP-SECRET-GUARDX-EVIDENCE-PAYLOAD"
        up = client.post(
            "/api/v1/evidence/upload",
            data={"title": "Encrypted Memo", "media_type": "note"},
            files={"file": ("secret.txt", secret_payload, "text/plain")},
            headers=hdr,
        )
        assert up.status_code == 201
        rec_data = up.json()
        assert rec_data["is_encrypted"] is True

        # Inspect file directly on disk -> MUST NOT match plaintext
        with SessionLocal() as db:
            row = db.get(EvidenceRecord, rec_data["id"])
            assert row is not None
            path = Path(get_settings().EVIDENCE_STORAGE_DIR).resolve() / Path(row.storage_key).name
            disk_bytes = path.read_bytes()
            assert secret_payload not in disk_bytes

        # Owner download decrypts cleanly back to exact plaintext
        dl = client.get(f"/api/v1/evidence/{rec_data['id']}/download", headers=hdr)
        assert dl.status_code == 200
        assert dl.content == secret_payload

        # Clean up
        client.delete(f"/api/v1/evidence/{rec_data['id']}", headers=hdr)


def test_journeys_deviation_weather_maps_analytics():
    with TestClient(app) as client:
        _d, hdr = _register(client, "eco")

        # Maps resources
        m = client.get("/api/v1/maps/resources")
        assert m.status_code == 200
        assert "map_tile_provider" in m.json()

        # Weather advisory (never throws 500 even if external API unavailable)
        w = client.get("/api/v1/alerts/weather?lat=37.7749&lng=-122.4194")
        assert w.status_code == 200
        assert "advisory" in w.json()

        # Journey lifecycle + deviation detection (>1.5 km jump)
        j = client.post(
            "/api/v1/journeys",
            json={"origin_label": "Start", "destination_label": "End", "latitude": 37.7749, "longitude": -122.4194},
            headers=hdr,
        )
        assert j.status_code == 201
        jid = j.json()["id"]

        ping = client.post(
            f"/api/v1/journeys/{jid}/locations",
            json={"latitude": 37.8100, "longitude": -122.4194, "battery_percent": 80},
            headers=hdr,
        )
        assert ping.status_code == 200
        assert ping.json()["deviation_detected"] is True

        done = client.post(f"/api/v1/journeys/{jid}/complete", headers=hdr)
        assert done.status_code == 200
        assert done.json()["status"] == "completed"

        # Real DB analytics aggregation
        an = client.get("/api/v1/analytics/trend?days=14", headers=hdr)
        assert an.status_code == 200
        assert an.json()["source"] == "real-db-aggregation"
        assert an.json()["summary"]["total_journeys"] >= 1


def test_background_worker_processes_overdue_checkins_and_queue():
    with TestClient(app) as client:
        _d, hdr = _register(client, "wrk")
        client.post(
            "/api/v1/contacts",
            json={"name": "Worker Contact", "relationship_label": "Parent", "phone": "+1 415 555 0177", "priority": 1},
            headers=hdr,
        )
        past = (datetime.now(timezone.utc) - timedelta(minutes=25)).isoformat()
        client.post(
            "/api/v1/check-ins",
            json={"title": "Worker Overdue Test", "destination": "Home", "reminder_at": past, "grace_minutes": 5},
            headers=hdr,
        )
        summary = asyncio.run(run_worker_once())
        assert summary["checkins"]["escalated_checkins"] >= 1
        assert summary["queue"]["processed"] >= 1

        q = client.get("/api/v1/notifications/queue", headers=hdr)
        assert q.status_code == 200
        assert len(q.json()) >= 1
        assert q.json()[0]["status"] == "simulated"


def test_gdpr_account_deletion_removes_user_and_vault_files():
    with TestClient(app) as client:
        _d, hdr = _register(client, "del")
        up = client.post(
            "/api/v1/evidence/upload",
            data={"title": "To Delete", "media_type": "note"},
            files={"file": ("gone.txt", b"delete me", "text/plain")},
            headers=hdr,
        )
        assert up.status_code == 201
        rec_id = up.json()["id"]

        with SessionLocal() as db:
            row = db.get(EvidenceRecord, rec_id)
            assert row is not None
            file_path = Path(get_settings().EVIDENCE_STORAGE_DIR).resolve() / Path(row.storage_key).name
            assert file_path.exists()

        dele = client.delete("/api/v1/users/me", headers=hdr)
        assert dele.status_code == 200
        assert dele.json()["evidence_files_removed"] == 1
        assert not file_path.exists()
        assert client.get("/api/v1/auth/me", headers=hdr).status_code == 401
