from __future__ import annotations

import math
from datetime import datetime, timezone

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models.entities import (
    CheckIn,
    CommunityIncident,
    EmergencyContact,
    EmergencyEvent,
    SafetyDigitalTwin,
    User,
)

SAFE_ROUTE_DISCLAIMER = (
    "Estimated safety information only, calculated from available community reports and baseline factors. "
    "GuardX never guarantees that any route or location is safe."
)

RISK_DISCLAIMER = (
    "AI Safety Score provides decision support based on available database records and baseline heuristics. "
    "It does not guarantee personal safety. Always call local emergency services for immediate danger."
)


def haversine_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    r = 6371.0
    dlat = math.radians(lat2 - lat1)
    dlon = math.radians(lon2 - lon1)
    a = math.sin(dlat / 2) ** 2 + math.cos(math.radians(lat1)) * math.cos(math.radians(lat2)) * math.sin(dlon / 2) ** 2
    return 2 * r * math.asin(min(1.0, math.sqrt(a)))


def point_to_segment_km(
    plat: float, plon: float, alat: float, alon: float, blat: float, blon: float
) -> float:
    # Planar approximation valid at urban corridor scale (< 50km)
    dx = blon - alon
    dy = blat - alat
    if dx == 0 and dy == 0:
        return haversine_km(plat, plon, alat, alon)
    t = max(0.0, min(1.0, ((plon - alon) * dx + (plat - alat) * dy) / (dx * dx + dy * dy)))
    return haversine_km(plat, plon, alat + t * dy, alon + t * dx)


def calculate_dynamic_risk_score(
    db: Session,
    *,
    user: User | None = None,
    latitude: float | None = None,
    longitude: float | None = None,
    hour_override: int | None = None,
) -> dict:
    now = datetime.now(timezone.utc)
    hour = hour_override if hour_override is not None else now.hour

    all_incidents = list(
        db.scalars(
            select(CommunityIncident).where(CommunityIncident.moderation_status != "resolved")
        ).all()
    )
    has_real_coords = latitude is not None and longitude is not None
    nearby_incidents: list[tuple[CommunityIncident, float | None]] = []
    severity_penalty = 0.0
    sev_weights = {"High": 9.0, "Moderate": 4.5, "Low": 2.0}

    for inc in all_incidents:
        created = inc.created_at
        if created.tzinfo is None:
            created = created.replace(tzinfo=timezone.utc)
        age_hours = max(0.0, (now - created).total_seconds() / 3600.0)
        recency_factor = max(0.25, 1.0 - age_hours / (24.0 * 7.0))  # 7-day decay
        weight = sev_weights.get(inc.severity, 3.0) * recency_factor

        if has_real_coords and inc.latitude is not None and inc.longitude is not None:
            dist = haversine_km(latitude, longitude, inc.latitude, inc.longitude)  # type: ignore[arg-type]
            if dist <= 3.0:
                proximity_factor = max(0.3, 1.0 - dist / 3.0)
                severity_penalty += weight * proximity_factor
                nearby_incidents.append((inc, round(dist, 2)))
        elif not has_real_coords:
            # Global database fallback when caller provides no coordinates
            severity_penalty += weight * 0.45
            nearby_incidents.append((inc, None))

    # Time-of-day baseline factor (heuristic, explicitly labeled)
    if 6 <= hour < 19:
        time_penalty = 2.0
        time_status = "Daylight Baseline"
        time_impact = "positive"
    elif 19 <= hour < 22:
        time_penalty = 8.0
        time_status = "Evening / Dusk"
        time_impact = "neutral"
    else:
        time_penalty = 16.0
        time_status = "Late Night"
        time_impact = "caution"

    # Historical user readiness factor (real DB records if signed in)
    readiness_bonus = 0.0
    history_note = "Sign in to factor in your personal emergency contacts, check-ins, and SOS history."
    data_sources: list[str] = []
    if all_incidents:
        data_sources.append(f"{len(all_incidents)} real community report(s)")
    else:
        data_sources.append("baseline-heuristic (0 unresolved reports in DB)")

    if user is not None:
        contacts_count = len(list(db.scalars(select(EmergencyContact.id).where(EmergencyContact.user_id == user.id)).all()))
        missed_checkins = len(
            list(
                db.scalars(
                    select(CheckIn.id).where(CheckIn.user_id == user.id, CheckIn.status == "escalated")
                ).all()
            )
        )
        active_sos = len(
            list(
                db.scalars(
                    select(EmergencyEvent.id).where(EmergencyEvent.user_id == user.id, EmergencyEvent.status == "active")
                ).all()
            )
        )
        if contacts_count >= 2:
            readiness_bonus += 4.0
        elif contacts_count == 1:
            readiness_bonus += 2.0
        if missed_checkins > 0:
            severity_penalty += min(10.0, missed_checkins * 3.0)
        if active_sos > 0:
            severity_penalty += 15.0
        history_note = (
            f"{contacts_count} saved contact(s), {missed_checkins} missed check-in(s), {active_sos} active SOS event(s)."
        )
        data_sources.append("authenticated user history")

    raw_score = 94.0 - min(45.0, severity_penalty) - time_penalty + readiness_bonus
    score = max(15, min(98, round(raw_score)))

    if len(all_incidents) == 0 and not has_real_coords:
        risk_level = "Insufficient Data"
    elif score >= 80:
        risk_level = "Low Risk"
    elif score >= 65:
        risk_level = "Moderate"
    elif score >= 45:
        risk_level = "Elevated"
    else:
        risk_level = "High Risk"

    confidence = 40
    if has_real_coords:
        confidence += 20
    if len(all_incidents) > 0:
        confidence += min(25, len(all_incidents) * 5)
    if user is not None:
        confidence += 10
    confidence = min(95, confidence)

    is_real_data = len(all_incidents) > 0 or user is not None
    factors = [
        {
            "id": "reports",
            "label": "Community Safety Reports",
            "status": f"{len(nearby_incidents)} nearby/active" if nearby_incidents else "None recorded",
            "impact": "high" if severity_penalty >= 12 else "caution" if severity_penalty >= 4 else "positive",
            "weight": 45,
            "source": "real-db" if all_incidents else "baseline",
            "explanation": (
                f"Weighted by severity, recency (7-day decay), and proximity within 3 km. Penalty: -{severity_penalty:.1f}."
                if all_incidents
                else "No unresolved community reports stored in the database yet."
            ),
        },
        {
            "id": "time",
            "label": "Time-of-Day Context",
            "status": time_status,
            "impact": time_impact,
            "weight": 30,
            "source": "heuristic",
            "explanation": f"Baseline lighting/activity adjustment for hour {hour:02d}:00 UTC (heuristic penalty: -{time_penalty:.0f}).",
        },
        {
            "id": "readiness",
            "label": "User Preparedness & History",
            "status": f"+{readiness_bonus:.0f} bonus" if user else "Guest baseline",
            "impact": "positive" if readiness_bonus >= 2 else "neutral",
            "weight": 25,
            "source": "real-db" if user else "baseline",
            "explanation": history_note,
        },
    ]

    recommendations: list[str] = []
    if len(nearby_incidents) > 0:
        recommendations.append("Review nearby community hazard reports before choosing your walking corridor.")
    if time_impact == "caution":
        recommendations.append("Enable Night Travel Mode and schedule an automated Safety Check-In with grace escalation.")
    if user is not None and readiness_bonus < 4.0:
        recommendations.append("Add at least 2 trusted emergency contacts in Safety Circle to improve readiness.")
    recommendations.append("Share an expiring live location link with explicit consent when traveling alone.")

    return {
        "score": score,
        "risk_level": risk_level,
        "confidence_percent": confidence,
        "data_mode": "hybrid-real-and-heuristic" if is_real_data else "baseline-estimated",
        "data_sources": data_sources,
        "nearby_incident_count": len(nearby_incidents),
        "updated_at": now.isoformat(),
        "coordinates": {"lat": latitude, "lng": longitude} if has_real_coords else None,
        "factors": factors,
        "recommendations": recommendations,
        "disclaimer": RISK_DISCLAIMER,
    }


def build_digital_twin_recommendations(twin: SafetyDigitalTwin, contacts_count: int) -> list[str]:
    recs: list[str] = []
    if contacts_count < 2:
        recs.append("Configure at least 2 emergency contacts in Safety Circle for redundant SOS coverage.")
    if twin.typical_travel_window in {"evening", "late_night"}:
        recs.append("Enable Night Travel Mode and schedule recurring arrival check-ins during late travel windows.")
    if twin.commute_mode == "walking":
        recs.append("Use SafeRoute comparison to favor well-lit primary streets with nearby safe havens.")
    elif twin.commute_mode == "transit":
        recs.append("Arm offline SMS fallback in case signal drops in underground stations or corridors.")
    if twin.travel_solo_frequency in {"often", "daily"}:
        recs.append("Set up an expiring live location share template before departing on solo trips.")
    if twin.emergency_readiness_level == "basic":
        recs.append("Complete your Emergency Medical Profile & run one simulated SOS drill.")
    if not recs:
        recs.append("Your Safety Digital Twin profile is well prepared. Review it monthly to keep preferences current.")
    return recs


def compare_safe_routes(
    db: Session,
    *,
    origin_lat: float,
    origin_lng: float,
    dest_lat: float,
    dest_lng: float,
    origin_label: str = "Origin",
    dest_label: str = "Destination",
) -> dict:
    direct_km = max(0.3, haversine_km(origin_lat, origin_lng, dest_lat, dest_lng))
    mid_lat = (origin_lat + dest_lat) / 2.0
    mid_lng = (origin_lng + dest_lng) / 2.0
    perp_lat = -(dest_lng - origin_lng) * 0.25
    perp_lng = (dest_lat - origin_lat) * 0.25

    incidents = list(
        db.scalars(
            select(CommunityIncident).where(CommunityIncident.moderation_status != "resolved")
        ).all()
    )
    geo_incidents = [i for i in incidents if i.latitude is not None and i.longitude is not None]

    templates = [
        {
            "id": "rt-direct",
            "name": "Direct Corridor",
            "mode": "fastest",
            "waypoints": [(origin_lat, origin_lng), (dest_lat, dest_lng)],
            "dist_mult": 1.0,
            "pace_min_per_km": 12.0,
            "base_score": 78,
            "stroke_color": "#F59E0B",
            "dashed": True,
        },
        {
            "id": "rt-north",
            "name": "Primary Lit Detour (North/East)",
            "mode": "safest",
            "waypoints": [(origin_lat, origin_lng), (mid_lat + perp_lat, mid_lng + perp_lng), (dest_lat, dest_lng)],
            "dist_mult": 1.18,
            "pace_min_per_km": 12.5,
            "base_score": 86,
            "stroke_color": "#00E5FF",
            "dashed": False,
        },
        {
            "id": "rt-south",
            "name": "Balanced Alternate (South/West)",
            "mode": "balanced",
            "waypoints": [(origin_lat, origin_lng), (mid_lat - perp_lat, mid_lng - perp_lng), (dest_lat, dest_lng)],
            "dist_mult": 1.12,
            "pace_min_per_km": 12.2,
            "base_score": 82,
            "stroke_color": "#14B8A6",
            "dashed": False,
        },
    ]

    sev_penalty = {"High": 14, "Moderate": 7, "Low": 3}
    results = []
    for tpl in templates:
        pts = tpl["waypoints"]
        hits = []
        penalty = 0
        for inc in geo_incidents:
            min_d = min(
                point_to_segment_km(inc.latitude, inc.longitude, pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1])  # type: ignore[arg-type]
                for i in range(len(pts) - 1)
            )
            if min_d <= 0.8:
                hits.append({"id": inc.id, "title": inc.title, "severity": inc.severity, "distance_km": round(min_d, 2)})
                penalty += sev_penalty.get(inc.severity, 5)

        est_score = max(20, min(95, tpl["base_score"] - penalty))
        dist_km = round(direct_km * tpl["dist_mult"], 2)
        duration_min = max(4, round(dist_km * tpl["pace_min_per_km"]))
        risk_label = "Low Estimated Risk" if est_score >= 80 else "Moderate Estimated Risk" if est_score >= 60 else "Elevated Estimated Risk"

        results.append(
            {
                "id": tpl["id"],
                "name": tpl["name"],
                "mode": tpl["mode"],
                "estimated_safety_score": est_score,
                "risk_level": risk_label,
                "distance_km": dist_km,
                "duration_min": duration_min,
                "nearby_hazards_count": len(hits),
                "nearby_hazards": hits[:5],
                "stroke_color": tpl["stroke_color"],
                "dashed": tpl["dashed"],
                "waypoints": [{"lat": p[0], "lng": p[1]} for p in pts],
                "description": (
                    f"{len(hits)} unresolved report(s) within 800m of this corridor (estimated geometry)."
                    if geo_incidents
                    else "No geocoded community reports in DB yet — score reflects baseline corridor estimate only."
                ),
            }
        )

    results.sort(key=lambda r: r["estimated_safety_score"], reverse=True)
    results[0]["badge"] = "Lowest Estimated Risk"

    return {
        "origin_label": origin_label,
        "destination_label": dest_label,
        "data_source": "real-db-incidents+estimated-corridors" if geo_incidents else "baseline-estimated-no-geo-incidents",
        "geocoded_incidents_evaluated": len(geo_incidents),
        "routes": results,
        "disclaimer": SAFE_ROUTE_DISCLAIMER,
    }
