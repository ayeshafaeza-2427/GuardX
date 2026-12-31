from __future__ import annotations

import uuid
from datetime import datetime, timedelta, timezone

from fastapi.testclient import TestClient

from app.core.database import SessionLocal
from app.main import app
from app.models.entities import LocationSharingPermission
from app.services.notifications import notification_service


def _register_user(client: TestClient, label: str) -> tuple[str, dict]:
    email = f"{label}-{uuid.uuid4().hex[:8]}@guardx.test"
    res = client.post(
        "/api/v1/auth/register",
        json={"full_name": f"Test {label}", "email": email, "password": "strongpassword123"},
    )
    assert res.status_code == 201, res.text
    data = res.json()
    return email, data


def _auth_header(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


def test_auth_lifecycle_and_protected_routes():
    with TestClient(app) as client:
        # Protected route rejects unauthenticated access
        assert client.get("/api/v1/contacts").status_code == 401
        assert client.get("/api/v1/auth/me").status_code == 401
        assert client.get("/api/v1/sos/active").status_code == 401

        email, reg = _register_user(client, "alice")
        access = reg["access_token"]
        refresh = reg["refresh_token"]

        # Duplicate registration rejected
        dup = client.post(
            "/api/v1/auth/register",
            json={"full_name": "Alice Dup", "email": email, "password": "strongpassword123"},
        )
        assert dup.status_code == 409

        # Bad password rejected
        bad = client.post("/api/v1/auth/login", json={"email": email, "password": "wrongpassword"})
        assert bad.status_code == 401

        # /me works with valid token
        me = client.get("/api/v1/auth/me", headers=_auth_header(access))
        assert me.status_code == 200
        assert me.json()["email"] == email

        # Sessions list includes current session
        sessions = client.get("/api/v1/auth/sessions", headers=_auth_header(access))
        assert sessions.status_code == 200
        assert any(s["is_current"] for s in sessions.json())

        # Refresh rotates token and revokes old access token
        refreshed = client.post("/api/v1/auth/refresh", json={"refresh_token": refresh})
        assert refreshed.status_code == 200
        new_access = refreshed.json()["access_token"]
        assert client.get("/api/v1/auth/me", headers=_auth_header(access)).status_code == 401
        assert client.get("/api/v1/auth/me", headers=_auth_header(new_access)).status_code == 200

        # Logout revokes current session
        lo = client.post("/api/v1/auth/logout", headers=_auth_header(new_access))
        assert lo.status_code == 200
        assert client.get("/api/v1/auth/me", headers=_auth_header(new_access)).status_code == 401


def test_profile_and_medical_persistence():
    with TestClient(app) as client:
        _email, reg = _register_user(client, "med")
        headers = _auth_header(reg["access_token"])

        patch = client.patch(
            "/api/v1/users/me",
            json={"full_name": "Maya Updated", "home_city": "San Francisco", "safety_mode": "night"},
            headers=headers,
        )
        assert patch.status_code == 200
        assert patch.json()["full_name"] == "Maya Updated"
        assert patch.json()["safety_mode"] == "night"

        med_save = client.put(
            "/api/v1/users/me/medical",
            json={
                "blood_type": "O+",
                "allergies": ["Penicillin"],
                "conditions": ["Asthma"],
                "medications": ["Inhaler"],
                "organ_donor": True,
                "share_on_sos_consent": True,
                "qr_visible_consent": False,
            },
            headers=headers,
        )
        assert med_save.status_code == 200
        med_get = client.get("/api/v1/users/me/medical", headers=headers)
        assert med_get.status_code == 200
        assert med_get.json()["blood_type"] == "O+"
        assert med_get.json()["allergies"] == ["Penicillin"]
        assert med_get.json()["share_on_sos_consent"] is True


def test_emergency_contacts_crud_and_isolation():
    with TestClient(app) as client:
        _ea, reg_a = _register_user(client, "usera")
        _eb, reg_b = _register_user(client, "userb")
        ha = _auth_header(reg_a["access_token"])
        hb = _auth_header(reg_b["access_token"])

        # Create
        created = client.post(
            "/api/v1/contacts",
            json={
                "name": "Dr. Arjun Rao",
                "relationship_label": "Primary",
                "phone": "+1 415 555 0142",
                "email": "arjun@example.com",
                "priority": 1,
                "sms_enabled": True,
                "push_enabled": True,
            },
            headers=ha,
        )
        assert created.status_code == 201
        cid = created.json()["id"]

        # Read
        listed = client.get("/api/v1/contacts", headers=ha)
        assert listed.status_code == 200
        assert len(listed.json()) == 1

        # Cross-user isolation
        assert client.get(f"/api/v1/contacts/{cid}", headers=hb).status_code == 404
        assert client.delete(f"/api/v1/contacts/{cid}", headers=hb).status_code == 404

        # Update
        upd = client.patch(f"/api/v1/contacts/{cid}", json={"priority": 2, "phone": "+1 415 555 0199"}, headers=ha)
        assert upd.status_code == 200
        assert upd.json()["priority"] == 2
        assert upd.json()["phone"] == "+1 415 555 0199"

        # Delete
        dele = client.delete(f"/api/v1/contacts/{cid}", headers=ha)
        assert dele.status_code == 200
        assert len(client.get("/api/v1/contacts", headers=ha).json()) == 0


def test_sos_full_lifecycle_honest_notifications_and_auto_revoke():
    with TestClient(app) as client:
        _e, reg = _register_user(client, "sos")
        headers = _auth_header(reg["access_token"])

        # Add a trusted contact first
        client.post(
            "/api/v1/contacts",
            json={"name": "Elena Lin", "relationship_label": "Sister", "phone": "+1 415 555 0188", "priority": 1},
            headers=headers,
        )

        # Activate simulated SOS WITH location permission
        act = client.post(
            "/api/v1/sos/activate",
            json={
                "mode": "standard",
                "location_permission_granted": True,
                "latitude": 37.7749,
                "longitude": -122.4194,
                "accuracy_meters": 5.0,
                "location_label": "Howard St",
                "is_simulated": True,
            },
            headers=headers,
        )
        assert act.status_code == 201, act.text
        ev = act.json()
        event_id = ev["id"]
        assert ev["status"] == "active"
        assert ev["is_simulated"] is True
        assert ev["latitude"] == 37.7749
        assert ev["share_url"] is not None
        raw_share_token = ev["share_url"].split("/")[-1]

        # Honest notification status: simulated, NEVER falsely "sent"
        contact_notif = [n for n in ev["notifications"] if n["layer"] == 1][0]
        assert contact_notif["delivery_status"] == "simulated"
        assert contact_notif["is_simulated"] is True

        # Active share URL works while SOS is active
        shared = client.get(f"/api/v1/locations/shared/{raw_share_token}")
        assert shared.status_code == 200
        assert shared.json()["latitude"] == 37.7749

        # Cancel SOS automatically revokes linked share
        cancelled = client.post(
            f"/api/v1/sos/{event_id}/cancel",
            json={"notes": "False alarm test"},
            headers=headers,
        )
        assert cancelled.status_code == 200
        assert cancelled.json()["status"] == "cancelled"
        assert client.get(f"/api/v1/locations/shared/{raw_share_token}").status_code == 410

        # Second SOS WITHOUT location permission -> no coords, no share URL -> resolve
        act2 = client.post(
            "/api/v1/sos/activate",
            json={"mode": "silent", "location_permission_granted": False, "is_simulated": False},
            headers=headers,
        )
        assert act2.status_code == 201
        ev2 = act2.json()
        assert ev2["latitude"] is None
        assert ev2["share_url"] is None

        # Even with is_simulated=False, default NOTIFICATION_PROVIDER=simulated logs "simulated"
        n2 = [n for n in ev2["notifications"] if n["layer"] == 1][0]
        assert n2["delivery_status"] == "simulated"

        ack = client.post(
            f"/api/v1/sos/{ev2['id']}/acknowledge",
            json={"acknowledged_by": "Elena Lin", "actor_type": "contact", "note": "On my way"},
            headers=headers,
        )
        assert ack.status_code == 200
        assert len(ack.json()["acknowledgments"]) == 1

        resolved = client.post(
            f"/api/v1/sos/{ev2['id']}/resolve",
            json={"notes": "Home safe"},
            headers=headers,
        )
        assert resolved.status_code == 200
        assert resolved.json()["status"] == "resolved"
        assert client.get("/api/v1/sos/active", headers=headers).json() is None

        hist = client.get("/api/v1/sos/history", headers=headers)
        assert hist.status_code == 200
        assert len(hist.json()) == 2


def test_live_location_sharing_ping_revoke_and_expiry():
    with TestClient(app) as client:
        _e, reg = _register_user(client, "loc")
        headers = _auth_header(reg["access_token"])

        # Reject without explicit permission
        denied = client.post(
            "/api/v1/locations/share",
            json={"recipient_label": "Friend", "duration_minutes": 30, "permission_granted": False},
            headers=headers,
        )
        assert denied.status_code == 400

        # Create share
        sh = client.post(
            "/api/v1/locations/share",
            json={
                "recipient_label": "Family",
                "duration_minutes": 30,
                "permission_granted": True,
                "latitude": 37.77,
                "longitude": -122.41,
            },
            headers=headers,
        )
        assert sh.status_code == 201
        share_id = sh.json()["id"]
        token = sh.json()["share_token"]

        # Ping updates coordinates
        ping = client.post(
            "/api/v1/locations/ping",
            json={"share_id": share_id, "latitude": 37.78, "longitude": -122.42, "battery_percent": 77},
            headers=headers,
        )
        assert ping.status_code == 200

        view = client.get(f"/api/v1/locations/shared/{token}")
        assert view.status_code == 200
        assert view.json()["latitude"] == 37.78

        # Revoke immediately blocks viewer (410)
        assert client.delete(f"/api/v1/locations/share/{share_id}", headers=headers).status_code == 200
        assert client.get(f"/api/v1/locations/shared/{token}").status_code == 410

        # Test automatic expiry enforcement (410)
        sh2 = client.post(
            "/api/v1/locations/share",
            json={"recipient_label": "Expiry Test", "duration_minutes": 15, "permission_granted": True},
            headers=headers,
        )
        share2_id = sh2.json()["id"]
        token2 = sh2.json()["share_token"]
        with SessionLocal() as db:
            row = db.get(LocationSharingPermission, share2_id)
            assert row is not None
            row.expires_at = datetime.now(timezone.utc) - timedelta(minutes=5)
            db.commit()
        assert client.get(f"/api/v1/locations/shared/{token2}").status_code == 410


def test_community_incidents_persistence_verify_and_filters():
    with TestClient(app) as client:
        _e1, reg1 = _register_user(client, "rep1")
        _e2, reg2 = _register_user(client, "rep2")
        h1 = _auth_header(reg1["access_token"])
        h2 = _auth_header(reg2["access_token"])

        # Auth required to submit
        assert (
            client.post(
                "/api/v1/incidents",
                json={
                    "title": "Unauth Test",
                    "location_label": "Nowhere",
                    "category": "Hazard",
                    "severity": "Low",
                    "description": "Should fail with 401",
                },
            ).status_code
            == 401
        )

        # Create report
        created = client.post(
            "/api/v1/incidents",
            json={
                "title": "Unlit Pedestrian Underpass",
                "location_label": "4th & Howard St",
                "category": "Lighting",
                "severity": "Moderate",
                "description": "Multiple overhead fixtures are completely dark.",
                "latitude": 37.781,
                "longitude": -122.404,
            },
            headers=h1,
        )
        assert created.status_code == 201
        inc_id = created.json()["id"]
        assert created.json()["moderation_status"] == "under_review"

        # Duplicate verify by same user does not increment
        v1 = client.post(f"/api/v1/incidents/{inc_id}/verify", headers=h1)
        assert v1.status_code == 200
        assert v1.json()["verified_count"] == 1

        # Second distinct user verifies -> count 2 and status promotes to verified
        v2 = client.post(f"/api/v1/incidents/{inc_id}/verify", headers=h2)
        assert v2.status_code == 200
        assert v2.json()["verified_count"] == 2
        assert v2.json()["moderation_status"] == "verified"

        # Filter & search
        found = client.get("/api/v1/incidents?category=Lighting&q=Underpass")
        assert found.status_code == 200
        assert any(i["id"] == inc_id for i in found.json())

        # Non-owner cannot delete (403); owner can delete
        assert client.delete(f"/api/v1/incidents/{inc_id}", headers=h2).status_code == 403
        assert client.delete(f"/api/v1/incidents/{inc_id}", headers=h1).status_code == 200


def test_unconfigured_external_provider_fails_honestly():
    import asyncio

    original = notification_service.settings.NOTIFICATION_PROVIDER
    original_url = notification_service.settings.ALERT_WEBHOOK_URL
    try:
        notification_service.settings.NOTIFICATION_PROVIDER = "webhook"
        notification_service.settings.ALERT_WEBHOOK_URL = ""
        res = asyncio.run(
            notification_service.notify_contact(
                event_id="ev-test",
                user_name="Alice",
                contact_name="Bob",
                phone="+14155550100",
                email=None,
                channel="sms",
                location_summary="37.77,-122.41",
                share_url=None,
                is_simulated_event=False,
            )
        )
        assert res.delivery_status == "failed"
        assert res.is_simulated is False
    finally:
        notification_service.settings.NOTIFICATION_PROVIDER = original
        notification_service.settings.ALERT_WEBHOOK_URL = original_url
