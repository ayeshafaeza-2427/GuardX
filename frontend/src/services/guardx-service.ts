import { API_CONFIG, apiRequest } from "@/lib/api-client";
import {
  MOCK_ALERTS,
  MOCK_ANALYTICS_TREND,
  MOCK_CHECK_INS,
  MOCK_CONTACTS,
  MOCK_COPILOT_MESSAGES,
  MOCK_DIGITAL_TWIN,
  MOCK_EVIDENCE,
  MOCK_FAMILY_MEMBERS,
  MOCK_GUARDIAN_REQUESTS,
  MOCK_INCIDENTS,
  MOCK_MEDICAL_PROFILE,
  MOCK_MODERATION_QUEUE,
  MOCK_PREPAREDNESS,
  MOCK_RESOURCES,
  MOCK_RESPONDER_INCIDENTS,
  MOCK_RISK_ASSESSMENT,
  MOCK_ROUTES,
  MOCK_SOS_EVENT,
  MOCK_USER,
} from "@/services/mock-data";
import type {
  AlertNotification,
  AnalyticsPoint,
  ApiResponse,
  CheckInItem,
  CommunityIncident,
  CopilotMessage,
  DigitalTwinSnapshot,
  EvidenceRecord,
  FamilyMember,
  GuardianRequest,
  LanguageCode,
  MedicalProfile,
  ModerationQueueItem,
  PreparednessItem,
  ResponderIncident,
  RiskAssessment,
  RouteOption,
  SafetyContact,
  SafetyResource,
  SosEvent,
  UserProfile,
} from "@/types/guardx";

function wrapMock<T>(data: T, disclaimer?: string): ApiResponse<T> {
  return {
    data,
    meta: {
      source: "mock",
      timestamp: new Date().toISOString(),
      disclaimer,
    },
  };
}

async function fetchOrMock<T>(path: string, mockFactory: () => T, disclaimer?: string): Promise<ApiResponse<T>> {
  if (API_CONFIG.useMockApi) {
    return wrapMock(mockFactory(), disclaimer);
  }
  const liveData = await apiRequest<T>(path);
  return {
    data: liveData,
    meta: { source: "live", timestamp: new Date().toISOString(), disclaimer },
  };
}

export const guardxService = {
  getUserProfile: () => fetchOrMock<UserProfile>("/users/me", () => MOCK_USER),

  getRiskAssessment: () =>
    fetchOrMock<RiskAssessment>("/risk/current", () => MOCK_RISK_ASSESSMENT, MOCK_RISK_ASSESSMENT.disclaimer),

  getDigitalTwin: () => fetchOrMock<DigitalTwinSnapshot[]>("/digital-twin/timeline", () => MOCK_DIGITAL_TWIN),

  getContacts: () => fetchOrMock<SafetyContact[]>("/contacts", () => MOCK_CONTACTS),

  getFamilyMembers: () => fetchOrMock<FamilyMember[]>("/circles/family", () => MOCK_FAMILY_MEMBERS),

  getRoutes: () => fetchOrMock<RouteOption[]>("/routes/compare", () => MOCK_ROUTES),

  getSafetyResources: () => fetchOrMock<SafetyResource[]>("/maps/resources", () => MOCK_RESOURCES),

  getCheckIns: () => fetchOrMock<CheckInItem[]>("/check-ins", () => MOCK_CHECK_INS),

  getActiveSos: () =>
    fetchOrMock<SosEvent>(
      "/sos/active",
      () => MOCK_SOS_EVENT,
      "Demonstration SOS simulation. Real emergency alerts are not dispatched in Phase 1."
    ),

  getGuardianRequests: () => fetchOrMock<GuardianRequest[]>("/guardians/requests", () => MOCK_GUARDIAN_REQUESTS),

  getIncidents: () => fetchOrMock<CommunityIncident[]>("/incidents", () => MOCK_INCIDENTS),

  getEvidence: () => fetchOrMock<EvidenceRecord[]>("/evidence", () => MOCK_EVIDENCE),

  getMedicalProfile: () => fetchOrMock<MedicalProfile>("/users/me/medical", () => MOCK_MEDICAL_PROFILE),

  getAlerts: () => fetchOrMock<AlertNotification[]>("/alerts", () => MOCK_ALERTS),

  getCopilotMessages: () => fetchOrMock<CopilotMessage[]>("/copilot/messages", () => MOCK_COPILOT_MESSAGES),

  getResponderIncidents: () => fetchOrMock<ResponderIncident[]>("/responders/queue", () => MOCK_RESPONDER_INCIDENTS),

  getModerationQueue: () => fetchOrMock<ModerationQueueItem[]>("/admin/moderation", () => MOCK_MODERATION_QUEUE),

  getAnalyticsTrend: () => fetchOrMock<AnalyticsPoint[]>("/analytics/trend", () => MOCK_ANALYTICS_TREND),

  getPreparedness: () => fetchOrMock<PreparednessItem[]>("/analytics/preparedness", () => MOCK_PREPAREDNESS),

  async askCopilot(prompt: string, language: LanguageCode): Promise<ApiResponse<CopilotMessage>> {
    if (!API_CONFIG.useMockApi) {
      const liveMsg = await apiRequest<CopilotMessage>("/copilot/chat", {
        method: "POST",
        body: JSON.stringify({ message: prompt, language }),
      });
      return { data: liveMsg, meta: { source: "live", timestamp: new Date().toISOString() } };
    }

    const lower = prompt.toLowerCase();
    let reply =
      "Based on current demo telemetry, your SoMa corridor safety score is 88/100 (Low Risk). I recommend staying on well-lit Howard St West and keeping your 8:00 PM check-in armed.";
    let quickActions: CopilotMessage["quickActions"] = [
      { label: "Compare Routes", href: "/map" },
      { label: "Open Risk Breakdown", href: "/intelligence" },
    ];

    if (lower.includes("first-aid") || lower.includes("first aid") || lower.includes("bleed") || lower.includes("asthma")) {
      reply =
        "First-Aid Guidance (Demo): Stay calm and move to a safe, lit space. For asthma flare-ups, help the person sit upright and use their prescribed rescue inhaler. For severe bleeding, apply firm direct pressure with clean cloth. Call 911 for life-threatening emergencies.";
      quickActions = [{ label: "Open Medical Profile", href: "/medical" }];
    } else if (lower.includes("earthquake") || lower.includes("flood") || lower.includes("disaster")) {
      reply =
        "Earthquake Drill: Drop to hands and knees, Cover head/neck under sturdy shelter, Hold On until shaking stops. After shaking, avoid damaged structures and monitor verified Disaster Alerts for shelter updates.";
      quickActions = [{ label: "Disaster Alert Center", href: "/alerts" }];
    } else if (lower.includes("voice") || lower.includes("sos") || lower.includes("test")) {
      reply =
        "Voice SOS Trigger (Demo): Your configured wake phrase is armed locally in simulation mode. You can run a safe hold-to-SOS drill on the Dashboard or open the simulated Active SOS screen — no real emergency calls will be made.";
      quickActions = [{ label: "Simulate Active SOS", href: "/sos" }];
    } else if (lower.includes("route") || lower.includes("walk") || lower.includes("night")) {
      reply =
        "Howard St West (92/100) is your highest-scoring walking route right now, passing 4 safe zones and UCSF Urgent Care. The fastest route (71/100) cuts past 2 reported streetlight outages.";
      quickActions = [{ label: "Start Journey Planner", href: "/journey" }];
    }

    const localizedPrefix =
      language === "hi"
        ? "[हिन्दी · Demo] "
        : language === "te"
          ? "[తెలుగు · Demo] "
          : language === "ur"
            ? "[اردو · Demo] "
            : "";

    return wrapMock<CopilotMessage>({
      id: `msg-${Date.now()}`,
      sender: "assistant",
      content: `${localizedPrefix}${reply}`,
      timestamp: new Date().toLocaleTimeString([], { hour: "numeric", minute: "2-digit" }),
      language,
      quickActions,
      note: "Decision-support demo response. Always call local emergency services for immediate danger.",
    });
  },

  async checkBackendHealth(): Promise<{
    online: boolean;
    status?: string;
    version?: string;
    database?: string;
    database_dialect?: string;
    postgis_enabled?: boolean;
    notification_provider?: string;
    tables_registered?: number;
  }> {
    try {
      const data = await apiRequest<{
        status: string;
        version?: string;
        database?: string;
        database_dialect?: string;
        postgis_enabled?: boolean;
        notification_provider?: string;
        tables_registered?: number;
      }>("/health", {
        timeoutMs: 3500,
        skipAuth: true,
      });
      return { online: true, ...data };
    } catch {
      return { online: false };
    }
  },
};
