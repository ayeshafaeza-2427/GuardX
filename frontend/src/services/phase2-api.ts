import { apiRequest, clearAuthTokens, setAuthTokens } from "@/lib/api-client";

export interface AuthUser {
  id: string;
  email: string;
  full_name: string;
  phone: string | null;
  role: string;
  preferred_language: "en" | "hi" | "te" | "ur";
  safety_mode: "standard" | "campus" | "solo" | "night" | "elderly";
  home_city: string | null;
  is_verified: boolean;
  created_at: string;
}

export interface AuthResponse {
  access_token: string;
  refresh_token: string;
  token_type: string;
  expires_at: string;
  user: AuthUser;
}

export interface SessionInfo {
  id: string;
  user_agent: string | null;
  ip_address: string | null;
  created_at: string;
  expires_at: string;
  revoked: boolean;
  is_current: boolean;
}

export interface BackendContact {
  id: string;
  name: string;
  relationship_label: string;
  phone: string;
  email: string | null;
  priority: number;
  sms_enabled: boolean;
  push_enabled: boolean;
  is_verified: boolean;
  created_at: string;
  updated_at: string;
}

export interface BackendNotificationRecord {
  id: string;
  layer: number;
  recipient_label: string;
  channel: string;
  provider_name: string;
  delivery_status: "pending" | "simulated" | "sent" | "delivered" | "failed" | "acknowledged" | "skipped";
  provider_message: string | null;
  is_simulated: boolean;
  sent_at: string | null;
  created_at: string;
}

export interface BackendAcknowledgment {
  id: string;
  acknowledged_by: string;
  actor_type: string;
  note: string | null;
  created_at: string;
}

export interface BackendSosEvent {
  id: string;
  mode: string;
  status: "active" | "cancelled" | "resolved";
  is_simulated: boolean;
  location_permission_granted: boolean;
  latitude: number | null;
  longitude: number | null;
  accuracy_meters: number | null;
  location_label: string | null;
  trigger_notes: string | null;
  resolution_notes: string | null;
  share_url: string | null;
  share_expires_at: string | null;
  created_at: string;
  updated_at: string;
  cancelled_at: string | null;
  resolved_at: string | null;
  notifications: BackendNotificationRecord[];
  acknowledgments: BackendAcknowledgment[];
}

export interface BackendLocationShare {
  id: string;
  recipient_label: string;
  sos_event_id: string | null;
  permission_granted: boolean;
  last_latitude: number | null;
  last_longitude: number | null;
  last_accuracy_meters: number | null;
  last_location_at: string | null;
  expires_at: string;
  revoked: boolean;
  is_active: boolean;
  share_token: string | null;
  share_path: string | null;
  created_at: string;
}

export interface BackendSharedLocationView {
  recipient_label: string;
  shared_by: string;
  latitude: number | null;
  longitude: number | null;
  accuracy_meters: number | null;
  last_location_at: string | null;
  expires_at: string;
  is_active: boolean;
}

export interface BackendIncident {
  id: string;
  title: string;
  location_label: string;
  category: string;
  severity: "Low" | "Moderate" | "High";
  description: string;
  latitude: number | null;
  longitude: number | null;
  reporter_id: string | null;
  reporter_label: string;
  verified_count: number;
  moderation_status: "under_review" | "verified" | "resolved" | "flagged";
  user_has_verified: boolean;
  created_at: string;
  updated_at: string;
}

export interface BackendMedicalProfile {
  full_name: string;
  blood_type: string | null;
  allergies: string[];
  conditions: string[];
  medications: string[];
  organ_donor: boolean;
  emergency_notes: string;
  primary_physician: string;
  share_on_sos_consent: boolean;
  qr_visible_consent: boolean;
}

export const authApi = {
  async register(input: { full_name: string; email: string; password: string; phone?: string }): Promise<AuthResponse> {
    const res = await apiRequest<AuthResponse>("/auth/register", {
      method: "POST",
      body: JSON.stringify(input),
      skipAuth: true,
    });
    setAuthTokens(res.access_token, res.refresh_token);
    return res;
  },

  async login(input: { email: string; password: string }): Promise<AuthResponse> {
    const res = await apiRequest<AuthResponse>("/auth/login", {
      method: "POST",
      body: JSON.stringify(input),
      skipAuth: true,
    });
    setAuthTokens(res.access_token, res.refresh_token);
    return res;
  },

  async logout(): Promise<void> {
    try {
      await apiRequest("/auth/logout", { method: "POST" });
    } finally {
      clearAuthTokens();
    }
  },

  async logoutAll(): Promise<{ revoked_count: number }> {
    const res = await apiRequest<{ revoked_count: number }>("/auth/logout-all", { method: "POST" });
    clearAuthTokens();
    return res;
  },

  me: () => apiRequest<AuthUser>("/auth/me"),
  listSessions: () => apiRequest<SessionInfo[]>("/auth/sessions"),
};

export const profileApi = {
  getMe: () => apiRequest<AuthUser>("/users/me"),
  updateMe: (input: Partial<Pick<AuthUser, "full_name" | "phone" | "preferred_language" | "safety_mode" | "home_city">>) =>
    apiRequest<AuthUser>("/users/me", { method: "PATCH", body: JSON.stringify(input) }),
  getMedical: () => apiRequest<BackendMedicalProfile>("/users/me/medical"),
  saveMedical: (input: Omit<BackendMedicalProfile, "full_name">) =>
    apiRequest<BackendMedicalProfile>("/users/me/medical", { method: "PUT", body: JSON.stringify(input) }),
};

export const contactsApi = {
  list: () => apiRequest<BackendContact[]>("/contacts"),
  create: (input: {
    name: string;
    relationship_label: string;
    phone: string;
    email?: string | null;
    priority: number;
    sms_enabled: boolean;
    push_enabled: boolean;
  }) => apiRequest<BackendContact>("/contacts", { method: "POST", body: JSON.stringify(input) }),
  update: (
    id: string,
    input: Partial<{
      name: string;
      relationship_label: string;
      phone: string;
      email: string | null;
      priority: number;
      sms_enabled: boolean;
      push_enabled: boolean;
    }>
  ) => apiRequest<BackendContact>(`/contacts/${id}`, { method: "PATCH", body: JSON.stringify(input) }),
  remove: (id: string) => apiRequest<{ status: string; id: string }>(`/contacts/${id}`, { method: "DELETE" }),
};

export const sosApi = {
  activate: (input: {
    mode: "standard" | "silent" | "voice" | "shake" | "offline_sms";
    location_permission_granted: boolean;
    latitude?: number | null;
    longitude?: number | null;
    accuracy_meters?: number | null;
    location_label?: string | null;
    trigger_notes?: string | null;
    is_simulated: boolean;
    share_duration_minutes?: number;
  }) => apiRequest<BackendSosEvent>("/sos/activate", { method: "POST", body: JSON.stringify(input) }),
  getActive: () => apiRequest<BackendSosEvent | null>("/sos/active"),
  getHistory: (limit = 25) => apiRequest<BackendSosEvent[]>(`/sos/history?limit=${limit}`),
  getById: (id: string) => apiRequest<BackendSosEvent>(`/sos/${id}`),
  cancel: (id: string, notes?: string) =>
    apiRequest<BackendSosEvent>(`/sos/${id}/cancel`, { method: "POST", body: JSON.stringify({ notes }) }),
  resolve: (id: string, notes?: string) =>
    apiRequest<BackendSosEvent>(`/sos/${id}/resolve`, { method: "POST", body: JSON.stringify({ notes }) }),
  acknowledge: (id: string, input: { acknowledged_by: string; actor_type: "contact" | "guardian" | "responder" | "user"; note?: string }) =>
    apiRequest<BackendSosEvent>(`/sos/${id}/acknowledge`, { method: "POST", body: JSON.stringify(input) }),
};

export const locationsApi = {
  createShare: (input: {
    recipient_label: string;
    duration_minutes: number;
    permission_granted: boolean;
    sos_event_id?: string | null;
    latitude?: number | null;
    longitude?: number | null;
    accuracy_meters?: number | null;
  }) => apiRequest<BackendLocationShare>("/locations/share", { method: "POST", body: JSON.stringify(input) }),
  listShares: () => apiRequest<BackendLocationShare[]>("/locations/share"),
  revokeShare: (id: string) => apiRequest<{ status: string; id: string }>(`/locations/share/${id}`, { method: "DELETE" }),
  ping: (input: {
    share_id?: string | null;
    sos_event_id?: string | null;
    latitude: number;
    longitude: number;
    accuracy_meters?: number | null;
    battery_percent?: number | null;
  }) => apiRequest("/locations/ping", { method: "POST", body: JSON.stringify(input) }),
  viewShared: (token: string) =>
    apiRequest<BackendSharedLocationView>(`/locations/shared/${encodeURIComponent(token)}`, { skipAuth: true }),
};

export const incidentsApi = {
  list: (params?: { category?: string; severity?: string; status?: string; q?: string }) => {
    const qs = new URLSearchParams();
    if (params?.category && params.category !== "All") qs.set("category", params.category);
    if (params?.severity && params.severity !== "All") qs.set("severity", params.severity);
    if (params?.status && params.status !== "All") qs.set("status", params.status);
    if (params?.q && params.q.trim()) qs.set("q", params.q.trim());
    const suffix = qs.toString() ? `?${qs.toString()}` : "";
    return apiRequest<BackendIncident[]>(`/incidents${suffix}`);
  },
  create: (input: {
    title: string;
    location_label: string;
    category: string;
    severity: "Low" | "Moderate" | "High";
    description: string;
    latitude?: number | null;
    longitude?: number | null;
  }) => apiRequest<BackendIncident>("/incidents", { method: "POST", body: JSON.stringify(input) }),
  verify: (id: string) => apiRequest<BackendIncident>(`/incidents/${id}/verify`, { method: "POST" }),
  update: (id: string, input: Partial<{ title: string; description: string; severity: "Low" | "Moderate" | "High"; moderation_status: "under_review" | "verified" | "resolved" | "flagged" }>) =>
    apiRequest<BackendIncident>(`/incidents/${id}`, { method: "PATCH", body: JSON.stringify(input) }),
  remove: (id: string) => apiRequest<{ status: string; id: string }>(`/incidents/${id}`, { method: "DELETE" }),
};
