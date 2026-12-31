from fastapi.testclient import TestClient

from app.core.database import Base
from app.main import app


def test_health_endpoints():
    with TestClient(app) as client:
        r_root = client.get("/health")
        assert r_root.status_code == 200
        body = r_root.json()
        assert body["status"] == "ok"
        assert body["app"] == "GuardX"
        assert body["database"] == "ok"
        assert body["tables_registered"] == 39
        assert "database_dialect" in body
        assert "postgis_enabled" in body
        assert "notification_provider" in body

        r_api = client.get("/api/v1/health")
        assert r_api.status_code == 200
        assert r_api.json()["tables_registered"] == len(Base.metadata.tables)


def test_openapi_schema_loads():
    with TestClient(app) as client:
        res = client.get("/openapi.json")
        assert res.status_code == 200
        paths = res.json()["paths"]
        for expected in [
            "/api/v1/auth/register",
            "/api/v1/auth/login",
            "/api/v1/auth/refresh",
            "/api/v1/auth/logout",
            "/api/v1/auth/me",
            "/api/v1/contacts",
            "/api/v1/sos/activate",
            "/api/v1/sos/active",
            "/api/v1/sos/history",
            "/api/v1/sos/{event_id}/cancel",
            "/api/v1/sos/{event_id}/resolve",
            "/api/v1/locations/share",
            "/api/v1/locations/shared/{raw_token}",
            "/api/v1/locations/ping",
            "/api/v1/incidents",
            "/api/v1/incidents/{incident_id}/verify",
        ]:
            assert expected in paths, f"Missing route: {expected}"


def test_copilot_chat_fallback(monkeypatch):
    from app.ai.provider import ai_provider

    monkeypatch.setattr(ai_provider.settings, "AI_PROVIDER", "fallback")
    with TestClient(app) as client:
        reg = client.post(
            "/api/v1/auth/register",
            json={"full_name": "Copilot User", "email": f"cp-{__import__('uuid').uuid4().hex[:8]}@guardx.test", "password": "strongpassword123"},
        )
        hdr = {"Authorization": f"Bearer {reg.json()['access_token']}"}
        res = client.post("/api/v1/copilot/chat", json={"message": "Give me a first-aid tip", "language": "en"}, headers=hdr)
        assert res.status_code == 200
        data = res.json()
        assert "First-aid" in data["assistant_message"]["content"]
        assert data["used_fallback"] is True
        assert "disclaimer" in data


def test_websocket_foundation():
    with TestClient(app) as client:
        with client.websocket_connect("/api/v1/ws/safety/demo-user") as ws:
            welcome = ws.receive_json()
            assert welcome["event"] == "connected"
            ws.send_text("ping")
            ack = ws.receive_json()
            assert ack["event"] == "ack"
            assert ack["echo"] == "ping"
