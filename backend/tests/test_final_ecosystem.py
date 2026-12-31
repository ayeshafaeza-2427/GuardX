from __future__ import annotations

import uuid

from fastapi.testclient import TestClient

from app.main import app


def _reg(client: TestClient, label: str) -> tuple[str, dict]:
    email = f"{label}-{uuid.uuid4().hex[:8]}@example.com"
    r = client.post(
        "/api/v1/auth/register",
        json={"full_name": f"User {label}", "email": email, "password": "StrongPassword123!"},
    )
    assert r.status_code == 201, r.text
    return r.json()["access_token"], r.json()["user"]


def test_account_based_guardian_circle_in_app_sos_and_report_export():
    with TestClient(app) as client:
        u1_tok, _u1 = _reg(client, "owner")
        u2_tok, u2 = _reg(client, "guard")
        h1 = {"Authorization": f"Bearer {u1_tok}"}
        h2 = {"Authorization": f"Bearer {u2_tok}"}

        # Create account-based Guardian Circle (zero phone number required!)
        c = client.post("/api/v1/circles/family", headers=h1, json={"name": "Campus Circle", "circle_type": "campus"})
        assert c.status_code == 201
        cid = c.json()["id"]

        inv = client.post(f"/api/v1/circles/family/{cid}/invites", headers=h1, json={"invitee_email": u2["email"]})
        assert inv.status_code == 201
        code = inv.json()["invite_code"]

        joined = client.post("/api/v1/circles/family/join", headers=h2, json={"invite_code": code})
        assert joined.status_code == 200

        # Activate SOS -> Guardian receives REAL persisted in-app notification
        sos = client.post("/api/v1/sos/activate", headers=h1, json={"mode": "standard", "is_simulated": True})
        assert sos.status_code == 201
        event_id = sos.json()["id"]

        notifs = client.get("/api/v1/notifications", headers=h2)
        assert notifs.status_code == 200
        assert any(n["related_id"] == event_id for n in notifs.json())

        # Export structured incident report
        rep = client.get(f"/api/v1/notifications/export-sos/{event_id}", headers=h1)
        assert rep.status_code == 200
        assert rep.json()["incident_id"] == event_id
        assert "forensic certification" in rep.json()["disclaimer"]

        # Resolve & revoke guardian
        done = client.post(f"/api/v1/sos/{event_id}/resolve", headers=h1, json={"notes": "Safe"})
        assert done.status_code == 200
        rev = client.delete(f"/api/v1/circles/family/{cid}/members/{u2['id']}", headers=h1)
        assert rev.status_code == 200


def test_curated_emergency_guide_and_abuse_flag():
    with TestClient(app) as client:
        g = client.get("/api/v1/ai/emergency-guide")
        assert g.status_code == 200
        assert len(g.json()["situations"]) == 8

        g2 = client.get("/api/v1/ai/emergency-guide?situation=being_followed")
        assert g2.status_code == 200
        assert "112" in g2.json()["emergency_numbers"]["IN"]

        tok, _ = _reg(client, "flag")
        h = {"Authorization": f"Bearer {tok}"}
        inc = client.post(
            "/api/v1/incidents",
            headers=h,
            json={"title": "Test Hazard", "location_label": "Demo Park", "category": "streetlight_outage", "severity": "Low", "description": "Testing abuse flag."},
        )
        assert inc.status_code == 201
        fl = client.post(f"/api/v1/incidents/{inc.json()['id']}/flag", headers=h)
        assert fl.status_code == 200
        assert fl.json()["moderation_status"] == "flagged"


def test_demo_seed_and_reset_isolated():
    with TestClient(app) as client:
        s = client.post("/api/v1/demo/seed")
        assert s.status_code == 200
        assert s.json()["is_demo"] is True
        r = client.post("/api/v1/demo/reset")
        assert r.status_code == 200
        assert r.json()["demo_users_removed"] == 2
