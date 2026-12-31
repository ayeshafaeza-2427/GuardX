from __future__ import annotations

import uuid
from datetime import datetime, timedelta, timezone

from fastapi.testclient import TestClient
from sqlalchemy import select

from app.core.database import SessionLocal
from app.main import app
from app.models.entities import Role, User


def _register(client: TestClient, label: str, role: str | None = None) -> tuple[str, dict, dict[str, str]]:
    email = f"{label}-{uuid.uuid4().hex[:8]}@guardx.test"
    res = client.post(
        "/api/v1/auth/register",
        json={"full_name": f"P3 {label}", "email": email, "password": "strongpassword123"},
    )
    assert res.status_code == 201, res.text
    data = res.json()
    if role:
        with SessionLocal() as db:
            r = db.scalar(select(Role).where(Role.name == role))
            if r is None:
                r = Role(name=role, description=f"{role} role")
                db.add(r)
                db.flush()
            u = db.get(User, data["user"]["id"])
            assert u is not None
            u.role_id = r.id
            db.commit()
    return email, data, {"Authorization": f"Bearer {data['access_token']}"}


def test_dynamic_ai_safety_score_and_saferoute():
    with TestClient(app) as client:
        _e, _d, hdr = _register(client, "risk")
        base_risk = client.get("/api/v1/risk/current?lat=37.7749&lng=-122.4194", headers=hdr)
        assert base_risk.status_code == 200
        base_score = base_risk.json()["score"]

        # Add high-severity geocoded incident near coordinate -> score should drop dynamically
        inc = client.post(
            "/api/v1/incidents",
            json={
                "title": "Test Dark Underpass",
                "location_label": "4th & Howard",
                "category": "Lighting",
                "severity": "High",
                "description": "Pitch black corridor hazard for dynamic risk verification.",
                "latitude": 37.7751,
                "longitude": -122.4191,
            },
            headers=hdr,
        )
        assert inc.status_code == 201

        after_risk = client.get("/api/v1/risk/current?lat=37.7749&lng=-122.4194", headers=hdr)
        assert after_risk.status_code == 200
        body = after_risk.json()
        assert body["score"] <= base_score
        assert body["nearby_incident_count"] >= 1
        assert "disclaimer" in body

        # SafeRoute comparison evaluates real DB incidents and carries disclaimer
        sr = client.post(
            "/api/v1/routes/compare",
            json={
                "origin_label": "A",
                "destination_label": "B",
                "origin_lat": 37.7749,
                "origin_lng": -122.4194,
                "dest_lat": 37.7850,
                "dest_lng": -122.4050,
            },
        )
        assert sr.status_code == 200
        srb = sr.json()
        assert len(srb["routes"]) == 3
        assert srb["geocoded_incidents_evaluated"] >= 1
        assert "never guarantees" in srb["disclaimer"].lower()


def test_copilot_history_and_isolation(monkeypatch):
    from app.ai.provider import ai_provider

    monkeypatch.setattr(ai_provider.settings, "AI_PROVIDER", "fallback")
    with TestClient(app) as client:
        _e1, _d1, h1 = _register(client, "cp1")
        _e2, _d2, h2 = _register(client, "cp2")

        r1 = client.post("/api/v1/copilot/chat", json={"message": "Earthquake drill tips", "language": "en"}, headers=h1)
        assert r1.status_code == 200
        conv_id = r1.json()["conversation_id"]
        assert r1.json()["used_fallback"] is True

        # Follow-up appends to same conversation
        r2 = client.post(
            "/api/v1/copilot/chat",
            json={"message": "What about night route?", "language": "en", "conversation_id": conv_id},
            headers=h1,
        )
        assert r2.status_code == 200
        msgs = client.get(f"/api/v1/copilot/conversations/{conv_id}/messages", headers=h1)
        assert msgs.status_code == 200
        assert len(msgs.json()) == 4

        # Cross-user isolation
        assert client.get(f"/api/v1/copilot/conversations/{conv_id}/messages", headers=h2).status_code == 404
        assert client.delete(f"/api/v1/copilot/conversations/{conv_id}", headers=h2).status_code == 404

        assert client.delete(f"/api/v1/copilot/conversations/{conv_id}", headers=h1).status_code == 200


def test_digital_twin_consent_crud_delete():
    with TestClient(app) as client:
        _e, _d, hdr = _register(client, "dt")
        # Require explicit consent
        bad = client.put(
            "/api/v1/digital-twin",
            json={"consent_granted": False, "commute_mode": "walking"},
            headers=hdr,
        )
        assert bad.status_code == 400

        saved = client.put(
            "/api/v1/digital-twin",
            json={
                "consent_granted": True,
                "commute_mode": "walking",
                "typical_travel_window": "late_night",
                "travel_solo_frequency": "daily",
                "emergency_readiness_level": "basic",
                "home_safe_zone_label": "Campus West",
            },
            headers=hdr,
        )
        assert saved.status_code == 200
        assert len(saved.json()["recommendations"]) >= 2

        assert client.delete("/api/v1/digital-twin", headers=hdr).status_code == 200
        assert client.get("/api/v1/digital-twin", headers=hdr).json() is None


def test_evidence_vault_private_upload_download_delete_and_isolation():
    with TestClient(app) as client:
        _e1, _d1, h1 = _register(client, "ev1")
        _e2, _d2, h2 = _register(client, "ev2")

        up = client.post(
            "/api/v1/evidence/upload",
            data={"title": "Voice Note Transcript", "media_type": "note", "notes": "Timestamped memo"},
            files={"file": ("memo.txt", b"GuardX private evidence payload", "text/plain")},
            headers=h1,
        )
        assert up.status_code == 201, up.text
        rec_id = up.json()["id"]
        assert len(up.json()["sha256_hash"]) == 64

        # Unauthenticated and cross-user access strictly blocked
        assert client.get(f"/api/v1/evidence/{rec_id}/download").status_code == 401
        assert client.get(f"/api/v1/evidence/{rec_id}/download", headers=h2).status_code == 404
        assert client.delete(f"/api/v1/evidence/{rec_id}", headers=h2).status_code == 404

        # Owner download works
        dl = client.get(f"/api/v1/evidence/{rec_id}/download", headers=h1)
        assert dl.status_code == 200
        assert dl.content == b"GuardX private evidence payload"

        # Disallowed file type rejected
        bad = client.post(
            "/api/v1/evidence/upload",
            data={"title": "Bad", "media_type": "note"},
            files={"file": ("script.exe", b"mz", "application/x-msdownload")},
            headers=h1,
        )
        assert bad.status_code == 415

        # Owner deletion succeeds & subsequent download returns 404
        assert client.delete(f"/api/v1/evidence/{rec_id}", headers=h1).status_code == 200
        assert client.get(f"/api/v1/evidence/{rec_id}/download", headers=h1).status_code == 404


def test_family_group_invite_sos_integration():
    with TestClient(app) as client:
        _e1, d1, h1 = _register(client, "fam1")
        e2, _d2, h2 = _register(client, "fam2")

        grp = client.post("/api/v1/circles/family", json={"name": "Test Family", "circle_type": "family"}, headers=h1)
        assert grp.status_code == 201
        cid = grp.json()["id"]

        inv = client.post(f"/api/v1/circles/family/{cid}/invites", json={"invitee_email": e2}, headers=h1)
        assert inv.status_code == 201
        code = inv.json()["invite_code"]

        joined = client.post("/api/v1/circles/family/join", json={"invite_code": code}, headers=h2)
        assert joined.status_code == 200
        assert len(joined.json()["members"]) == 2

        # Enable location consent for user 1
        perm = client.patch(f"/api/v1/circles/family/{cid}/permissions", json={"share_live_location": True}, headers=h1)
        assert perm.status_code == 200

        # Trigger simulated SOS -> Layer 2 notifies family peer honestly as simulated
        sos = client.post(
            "/api/v1/sos/activate",
            json={"mode": "standard", "location_permission_granted": True, "latitude": 37.77, "longitude": -122.41, "is_simulated": True},
            headers=h1,
        )
        assert sos.status_code == 201
        layer2 = [n for n in sos.json()["notifications"] if n["layer"] == 2]
        assert len(layer2) == 1
        assert layer2[0]["delivery_status"] == "simulated"
        assert d1["user"]["id"] != ""


def test_guardian_kyc_admin_moderation_responder_and_rbac():
    with TestClient(app) as client:
        _eu, _du, h_user = _register(client, "member")
        _eg, _dg, h_guard = _register(client, "guard")
        _ea, _da, h_admin = _register(client, "adm", role="admin")
        _er, _dr, h_resp = _register(client, "rsp", role="responder")

        # RBAC blocks normal user from admin/responder endpoints
        assert client.get("/api/v1/admin/stats", headers=h_user).status_code == 403
        assert client.get("/api/v1/admin/audit-logs", headers=h_user).status_code == 403
        assert client.get("/api/v1/responders/queue", headers=h_user).status_code == 403

        # Guardian registers (pending) and CANNOT go on duty until approved
        reg = client.post("/api/v1/guardians/register", json={"radius_meters": 1500}, headers=h_guard)
        assert reg.status_code == 201
        gid = reg.json()["id"]
        assert client.patch("/api/v1/guardians/me/duty", json={"on_duty": True}, headers=h_guard).status_code == 403

        # Admin approves guardian KYC
        ver = client.patch(f"/api/v1/admin/guardians/{gid}/verify", json={"kyc_status": "approved"}, headers=h_admin)
        assert ver.status_code == 200
        assert client.patch("/api/v1/guardians/me/duty", json={"on_duty": True}, headers=h_guard).status_code == 200

        # Member creates assistance request -> approved guardian accepts -> completes
        req = client.post(
            "/api/v1/guardians/requests",
            json={"corridor": "3rd & Folsom", "request_type": "Escort Request", "urgency": "HIGH", "summary": "Need peer escort to station."},
            headers=h_user,
        )
        assert req.status_code == 201
        rid = req.json()["id"]
        acc = client.post(f"/api/v1/guardians/requests/{rid}/accept", headers=h_guard)
        assert acc.status_code == 200
        assert acc.json()["status"] == "accepted"

        # Responder views queue & assigns unit internally (honest notice)
        sos = client.post("/api/v1/sos/activate", json={"mode": "standard", "is_simulated": True}, headers=h_user)
        eid = sos.json()["id"]
        q = client.get("/api/v1/responders/queue", headers=h_resp)
        assert q.status_code == 200
        assign = client.post(f"/api/v1/responders/events/{eid}/assign", json={"unit_code": "GX-01"}, headers=h_resp)
        assert assign.status_code == 200
        assert assign.json()["status"] == "assigned_internal_only"

        # Admin stats & audit logs return real counts
        stats = client.get("/api/v1/admin/stats", headers=h_admin)
        assert stats.status_code == 200
        assert stats.json()["approved_guardians"] >= 1
        logs = client.get("/api/v1/admin/audit-logs", headers=h_admin)
        assert logs.status_code == 200
        assert len(logs.json()) >= 1


def test_checkin_overdue_escalation():
    with TestClient(app) as client:
        _e, _d, hdr = _register(client, "chk")
        client.post(
            "/api/v1/contacts",
            json={"name": "Trusted Sister", "relationship_label": "Sister", "phone": "+1 415 555 0109", "priority": 1},
            headers=hdr,
        )
        past = (datetime.now(timezone.utc) - timedelta(minutes=30)).isoformat()
        created = client.post(
            "/api/v1/check-ins",
            json={"title": "Past Due Walk", "destination": "Home", "reminder_at": past, "grace_minutes": 5},
            headers=hdr,
        )
        assert created.status_code == 201
        assert created.json()["is_overdue"] is True

        ev = client.post("/api/v1/check-ins/evaluate-overdue?is_simulated=true", headers=hdr)
        assert ev.status_code == 200
        body = ev.json()
        assert body["escalated_count"] == 1
        assert body["escalated"][0]["notifications"][0]["delivery_status"] == "simulated"
