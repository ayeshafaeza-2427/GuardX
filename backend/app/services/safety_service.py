from __future__ import annotations

from datetime import datetime, timezone

from app.schemas.domains import SosTriggerRequest


class SafetyFoundationService:
    """Business logic foundation for Phase 1.

    Explicitly tags all emergency triggers as simulated until Phase 2 wires real
    notification delivery gateways and human-in-the-loop verification.
    """

    @staticmethod
    def build_simulated_sos_payload(req: SosTriggerRequest) -> dict:
        return {
            "event_id": "SOS-DEMO-9421",
            "status": "simulated_active",
            "is_simulated": True,
            "requested_mode": req.mode,
            "coordinates": {"lat": req.latitude, "lng": req.longitude},
            "location_label": req.location_label,
            "created_at": datetime.now(timezone.utc).isoformat(),
            "notice": (
                "Phase 1 backend foundation: NO real SMS, push notification, or emergency services dispatch "
                "was triggered."
            ),
            "layers": [
                {"layer": 1, "title": "Trusted Contacts", "status": "simulated_pending"},
                {"layer": 2, "title": "Community Guardians", "status": "simulated_pending"},
                {"layer": 3, "title": "Emergency Services", "status": "not_dispatched_phase1"},
            ],
        }


safety_service = SafetyFoundationService()
