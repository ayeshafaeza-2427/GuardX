import { API_CONFIG, apiRequest, getAccessToken } from "@/lib/api-client";

export interface DynamicRiskResponse {
  score: number;
  risk_level: string;
  confidence_percent: number;
  data_mode: string;
  data_sources: string[];
  nearby_incident_count: number;
  updated_at: string;
  coordinates: { lat: number; lng: number } | null;
  factors: Array<{
    id: string;
    label: string;
    status: string;
    impact: "positive" | "neutral" | "caution" | "high";
    weight: number;
    source: string;
    explanation: string;
  }>;
  recommendations: string[];
  disclaimer: string;
}

export interface TwinTimelineItem {
  id: string;
  time_label: string;
  score: number;
  risk_level: string;
  data_mode: string;
  nearby_incident_count: number;
  summary: string;
}

export interface DigitalTwinProfile {
  id: string;
  consent_granted: boolean;
  commute_mode: "walking" | "transit" | "driving" | "cycling" | "mixed";
  typical_travel_window: "morning" | "afternoon" | "evening" | "late_night" | "variable";
  travel_solo_frequency: "rarely" | "sometimes" | "often" | "daily";
  emergency_readiness_level: "basic" | "moderate" | "high";
  home_safe_zone_label: string | null;
  preferred_safe_havens: string[];
  opted_in_factors: string[];
  notes: string | null;
  recommendations: string[];
  updated_at: string;
}

export interface SafeRouteResult {
  id: string;
  name: string;
  badge?: string;
  mode: string;
  estimated_safety_score: number;
  risk_level: string;
  distance_km: number;
  duration_min: number;
  nearby_hazards_count: number;
  nearby_hazards: Array<{ id: string; title: string; severity: string; distance_km: number }>;
  stroke_color: string;
  dashed: boolean;
  waypoints: Array<{ lat: number; lng: number }>;
  description: string;
}

export interface SafeRouteComparison {
  origin_label: string;
  destination_label: string;
  data_source: string;
  geocoded_incidents_evaluated: number;
  routes: SafeRouteResult[];
  disclaimer: string;
}

export interface CopilotConversation {
  id: string;
  title: string;
  language: string;
  created_at: string;
  updated_at: string;
}

export interface CopilotChatMsg {
  id: string;
  conversation_id: string;
  sender: "user" | "assistant";
  content: string;
  provider: string;
  metadata?: { model?: string; used_fallback?: boolean; confidence_note?: string; disclaimer?: string };
  created_at: string;
}

export interface VaultRecord {
  id: string;
  title: string;
  media_type: string;
  original_filename: string;
  content_type: string;
  size_bytes: number;
  notes: string | null;
  event_id: string | null;
  sha256_hash: string;
  is_encrypted: boolean;
  shared_with: string[];
  download_path: string;
  created_at: string;
  updated_at: string;
}

export interface FamilyCircleRecord {
  id: string;
  name: string;
  circle_type: string;
  owner_id: string;
  members: Array<{
    id: string;
    user_id: string;
    full_name: string;
    email: string;
    member_role: string;
    share_live_location: boolean;
  }>;
  pending_invites: Array<{
    id: string;
    invitee_email: string;
    invite_code: string;
    expires_at: string;
    status: string;
  }>;
  created_at: string;
}

export interface GuardianProfile {
  id: string;
  user_id: string;
  badge_code: string;
  kyc_status: "pending" | "approved" | "rejected";
  on_duty: boolean;
  radius_meters: number;
  created_at: string;
}

export interface GuardianReqRecord {
  id: string;
  requester_user_id: string;
  assigned_guardian_id: string | null;
  corridor: string;
  request_type: string;
  urgency: "LOW" | "MEDIUM" | "HIGH";
  summary: string;
  status: string;
  disclaimer: string;
  created_at: string;
}

export interface CheckInRecord {
  id: string;
  title: string;
  destination: string;
  reminder_at: string;
  escalation_at: string;
  grace_minutes: number;
  status: string;
  recurring_days: string[];
  is_overdue: boolean;
  created_at: string;
}

export interface AdminStats {
  total_users: number;
  active_sos_events: number;
  total_sos_events: number;
  total_incidents: number;
  pending_incidents: number;
  total_guardians: number;
  approved_guardians: number;
  pending_guardians: number;
  evidence_records: number;
  missed_checkins: number;
  open_guardian_requests: number;
}

export interface AdminIncidentRow {
  id: string;
  title: string;
  category: string;
  severity: string;
  location_label: string;
  moderation_status: string;
  verified_count: number;
  created_at: string;
}

export interface AdminGuardianRow {
  id: string;
  user_id: string;
  full_name: string;
  email: string;
  badge_code: string;
  kyc_status: "pending" | "approved" | "rejected";
  on_duty: boolean;
  radius_meters: number;
}

export interface AuditLogRow {
  id: string;
  actor_user_id: string | null;
  action: string;
  resource_type: string;
  resource_id: string | null;
  details: Record<string, unknown>;
  created_at: string;
}

export interface ResponderQueueRow {
  id: string;
  mode: string;
  status: string;
  is_simulated: boolean;
  subject_name: string;
  location_label: string;
  latitude: number | null;
  longitude: number | null;
  assigned_unit: string | null;
  eta_seconds: number | null;
  notice: string;
  created_at: string;
}

export const intelligenceApi = {
  getRisk: (lat?: number, lng?: number) => {
    const qs = lat !== undefined && lng !== undefined ? `?lat=${lat}&lng=${lng}` : "";
    return apiRequest<DynamicRiskResponse>(`/risk/current${qs}`);
  },
  getTimeline: () => apiRequest<TwinTimelineItem[]>("/digital-twin/timeline"),
  getTwin: () => apiRequest<DigitalTwinProfile | null>("/digital-twin"),
  saveTwin: (input: {
    consent_granted: boolean;
    commute_mode: DigitalTwinProfile["commute_mode"];
    typical_travel_window: DigitalTwinProfile["typical_travel_window"];
    travel_solo_frequency: DigitalTwinProfile["travel_solo_frequency"];
    emergency_readiness_level: DigitalTwinProfile["emergency_readiness_level"];
    home_safe_zone_label?: string | null;
    preferred_safe_havens?: string[];
    opted_in_factors?: string[];
    notes?: string | null;
  }) => apiRequest<DigitalTwinProfile>("/digital-twin", { method: "PUT", body: JSON.stringify(input) }),
  deleteTwin: () => apiRequest<{ status: string; deleted: boolean }>("/digital-twin", { method: "DELETE" }),
  compareRoutes: (input: {
    origin_label: string;
    destination_label: string;
    origin_lat: number;
    origin_lng: number;
    dest_lat: number;
    dest_lng: number;
  }) => apiRequest<SafeRouteComparison>("/routes/compare", { method: "POST", body: JSON.stringify(input) }),
};

export const copilotApi = {
  listConversations: () => apiRequest<CopilotConversation[]>("/copilot/conversations"),
  getMessages: (convId: string) => apiRequest<CopilotChatMsg[]>(`/copilot/conversations/${convId}/messages`),
  deleteConversation: (convId: string) =>
    apiRequest<{ status: string; id: string }>(`/copilot/conversations/${convId}`, { method: "DELETE" }),
  chat: (input: { message: string; language: string; conversation_id?: string | null }) =>
    apiRequest<{
      conversation_id: string;
      user_message: CopilotChatMsg;
      assistant_message: CopilotChatMsg;
      provider: string;
      used_fallback: boolean;
      disclaimer: string;
    }>("/copilot/chat", { method: "POST", timeoutMs: 30000, body: JSON.stringify(input) }),
};

export const evidenceApi = {
  list: () => apiRequest<VaultRecord[]>("/evidence"),
  async upload(formData: FormData): Promise<VaultRecord> {
    const token = getAccessToken();
    const res = await fetch(`${API_CONFIG.baseUrl}/evidence/upload`, {
      method: "POST",
      headers: token ? { Authorization: `Bearer ${token}` } : undefined,
      body: formData,
    });
    if (!res.ok) {
      const err = await res.json().catch(() => ({}));
      const msg = err?.error?.message || err?.detail || `Upload failed (${res.status})`;
      throw new Error(msg);
    }
    return res.json();
  },
  async downloadBlob(id: string, filename: string): Promise<void> {
    const token = getAccessToken();
    const res = await fetch(`${API_CONFIG.baseUrl}/evidence/${id}/download`, {
      headers: token ? { Authorization: `Bearer ${token}` } : undefined,
    });
    if (!res.ok) throw new Error(`Download failed (${res.status})`);
    const blob = await res.blob();
    const url = URL.createObjectURL(blob);
    const a = document.createElement("a");
    a.href = url;
    a.download = filename;
    document.body.appendChild(a);
    a.click();
    a.remove();
    URL.revokeObjectURL(url);
  },
  remove: (id: string) => apiRequest<{ status: string; id: string }>(`/evidence/${id}`, { method: "DELETE" }),
};

export const familyApi = {
  list: () => apiRequest<FamilyCircleRecord[]>("/circles/family"),
  create: (input: { name: string; circle_type: string }) =>
    apiRequest<FamilyCircleRecord>("/circles/family", { method: "POST", body: JSON.stringify(input) }),
  invite: (circleId: string, invitee_email: string) =>
    apiRequest<{ invite_code: string; invitee_email: string; note: string }>(`/circles/family/${circleId}/invites`, {
      method: "POST",
      body: JSON.stringify({ invitee_email }),
    }),
  join: (invite_code: string) =>
    apiRequest<FamilyCircleRecord>("/circles/family/join", { method: "POST", body: JSON.stringify({ invite_code }) }),
  setLocationPermission: (circleId: string, share_live_location: boolean) =>
    apiRequest<FamilyCircleRecord>(`/circles/family/${circleId}/permissions`, {
      method: "PATCH",
      body: JSON.stringify({ share_live_location }),
    }),
  removeMember: (circleId: string, userId: string) =>
    apiRequest<{ status: string }>(`/circles/family/${circleId}/members/${userId}`, { method: "DELETE" }),
};

export const guardiansApi = {
  me: () => apiRequest<GuardianProfile | null>("/guardians/me"),
  register: (radius_meters = 1000) =>
    apiRequest<GuardianProfile>("/guardians/register", { method: "POST", body: JSON.stringify({ radius_meters }) }),
  setDuty: (on_duty: boolean) =>
    apiRequest<GuardianProfile>("/guardians/me/duty", { method: "PATCH", body: JSON.stringify({ on_duty }) }),
  listRequests: () => apiRequest<GuardianReqRecord[]>("/guardians/requests"),
  createRequest: (input: { corridor: string; request_type: string; urgency: "LOW" | "MEDIUM" | "HIGH"; summary: string }) =>
    apiRequest<GuardianReqRecord>("/guardians/requests", { method: "POST", body: JSON.stringify(input) }),
  acceptRequest: (id: string) => apiRequest<GuardianReqRecord>(`/guardians/requests/${id}/accept`, { method: "POST" }),
  updateStatus: (id: string, new_status: "completed" | "cancelled" | "reported") =>
    apiRequest<GuardianReqRecord>(`/guardians/requests/${id}/status?new_status=${new_status}`, { method: "POST" }),
};

export const checkInsApi = {
  list: () => apiRequest<CheckInRecord[]>("/check-ins"),
  create: (input: { title: string; destination: string; reminder_at: string; grace_minutes: number }) =>
    apiRequest<CheckInRecord>("/check-ins", { method: "POST", body: JSON.stringify(input) }),
  confirm: (id: string) => apiRequest<CheckInRecord>(`/check-ins/${id}/confirm`, { method: "POST" }),
  extend: (id: string, minutes = 10) =>
    apiRequest<CheckInRecord>(`/check-ins/${id}/extend?minutes=${minutes}`, { method: "POST" }),
  evaluateOverdue: (is_simulated = true) =>
    apiRequest<{ evaluated: number; escalated_count: number }>(`/check-ins/evaluate-overdue?is_simulated=${is_simulated}`, {
      method: "POST",
    }),
  remove: (id: string) => apiRequest<{ status: string }>(`/check-ins/${id}`, { method: "DELETE" }),
};

export const adminApi = {
  stats: () => apiRequest<AdminStats>("/admin/stats"),
  moderation: () => apiRequest<AdminIncidentRow[]>("/admin/moderation"),
  moderateIncident: (id: string, moderation_status: "under_review" | "verified" | "resolved" | "flagged") =>
    apiRequest(`/admin/incidents/${id}/moderate`, { method: "PATCH", body: JSON.stringify({ moderation_status }) }),
  guardians: () => apiRequest<AdminGuardianRow[]>("/admin/guardians"),
  verifyGuardian: (id: string, kyc_status: "pending" | "approved" | "rejected") =>
    apiRequest(`/admin/guardians/${id}/verify`, { method: "PATCH", body: JSON.stringify({ kyc_status }) }),
  auditLogs: () => apiRequest<AuditLogRow[]>("/admin/audit-logs"),
  responderQueue: () => apiRequest<ResponderQueueRow[]>("/responders/queue"),
  assignUnit: (eventId: string, unit_code: string, eta_seconds = 300) =>
    apiRequest(`/responders/events/${eventId}/assign`, {
      method: "POST",
      body: JSON.stringify({ unit_code, eta_seconds }),
    }),
  resolveEvent: (eventId: string) =>
    apiRequest(`/responders/events/${eventId}/resolve`, { method: "POST" }),
};
