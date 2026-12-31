export type UserRole = "user" | "guardian" | "responder" | "admin";

export type AlertDeliveryStatus = "pending" | "sent" | "delivered" | "acknowledged" | "failed" | "resolved";

export type SafetyMode = "standard" | "campus" | "solo" | "night" | "elderly";

export type LanguageCode = "en" | "hi" | "te" | "ur";

export interface ApiMeta {
  source: "mock" | "live";
  timestamp: string;
  disclaimer?: string;
}

export interface ApiResponse<T> {
  data: T;
  meta: ApiMeta;
}

export interface UserProfile {
  id: string;
  fullName: string;
  email: string;
  phone: string;
  role: UserRole;
  locationLabel: string;
  coordinates: { lat: number; lng: number };
  batteryPercent: number;
  networkStatus: "5G" | "4G" | "Offline";
  gpsAccuracyMeters: number;
  language: LanguageCode;
  safetyMode: SafetyMode;
  offlineReady: boolean;
  lastSyncedLabel: string;
}

export interface RiskFactor {
  id: string;
  label: string;
  status: string;
  impact: "positive" | "neutral" | "caution" | "high";
  weight: number;
  explanation: string;
}

export interface RiskAssessment {
  score: number;
  riskLevel: "Low Risk" | "Moderate" | "Elevated" | "High Risk";
  confidencePercent: number;
  updatedLabel: string;
  locationLabel: string;
  factors: RiskFactor[];
  recommendations: string[];
  disclaimer: string;
}

export interface DigitalTwinSnapshot {
  id: string;
  timeLabel: string;
  score: number;
  lighting: "Optimal" | "Moderate" | "Low";
  footTraffic: "High" | "Moderate" | "Low";
  safeZonesNearby: number;
  transitActive: boolean;
  summary: string;
}

export interface SafetyContact {
  id: string;
  name: string;
  relationship: string;
  initials: string;
  phone: string;
  email: string;
  priority: number;
  online: boolean;
  liveLocationShared: boolean;
  smsEnabled: boolean;
  pushEnabled: boolean;
  avatarTone: "cyan" | "violet" | "teal" | "amber";
}

export interface FamilyMember {
  id: string;
  name: string;
  relation: string;
  initials: string;
  mode: SafetyMode;
  status: "Safe" | "Moving" | "Check-In Due" | "Offline";
  locationLabel: string;
  lastCheckIn: string;
  batteryPercent: number;
  safetyScore: number;
  geofenceStatus: "Inside Safe Zone" | "In Transit" | "Outside Zone";
}

export interface RouteOption {
  id: string;
  name: string;
  badge?: string;
  mode: "safest" | "transit" | "balanced" | "fastest" | "night_lit";
  score: number;
  durationMin: number;
  distanceKm: number;
  safeZones: number;
  riskLabel: string;
  description: string;
  highlights: string[];
  pathPoints: Array<{ x: number; y: number }>;
  strokeColor: string;
  dashed?: boolean;
}

export interface SafetyResource {
  id: string;
  name: string;
  type: "hospital" | "police" | "transit" | "shelter" | "guardian";
  distanceMeters: number;
  open24x7: boolean;
  x: number;
  y: number;
}

export interface CheckInItem {
  id: string;
  title: string;
  destination: string;
  departedAt: string;
  reminderAt: string;
  escalationAt: string;
  graceMinutes: number;
  status: "active" | "confirmed" | "escalated" | "scheduled";
  recurringDays?: string[];
  notifiedContacts: string[];
}

export interface EmergencyLayerState {
  layer: 1 | 2 | 3;
  title: string;
  status: AlertDeliveryStatus;
  badgeText: string;
  detail: string;
  recipients?: Array<{
    name: string;
    status: string;
    channel: string;
    timestamp: string;
  }>;
}

export interface SosEvent {
  id: string;
  active: boolean;
  isSimulated: boolean;
  mode: "standard" | "silent" | "voice" | "shake" | "offline_sms";
  elapsedSeconds: number;
  locationLabel: string;
  coordinates: { lat: number; lng: number };
  audioRecording: boolean;
  layers: EmergencyLayerState[];
}

export interface GuardianRequest {
  id: string;
  corridor: string;
  distanceMeters: number;
  urgency: "HIGH" | "MEDIUM" | "LOW";
  type: string;
  summary: string;
  timeAgo: string;
  status: "open" | "accepted" | "declined" | "reported";
}

export interface CommunityIncident {
  id: string;
  title: string;
  location: string;
  category: "Lighting" | "Transit" | "Hazard" | "Suspicious Activity" | "Weather" | "Medical";
  severity: "Low" | "Moderate" | "High";
  reportedBy: string;
  timeAgo: string;
  verifiedCount: number;
  status: "Verified" | "Under Review" | "Resolved";
  description: string;
}

export interface EvidenceRecord {
  id: string;
  title: string;
  type: "audio" | "photo" | "telemetry" | "note";
  timestamp: string;
  sha256Short: string;
  sizeLabel: string;
  eventRef: string;
  encrypted: boolean;
  sharedWith: string[];
  summary: string;
}

export interface MedicalProfile {
  fullName: string;
  bloodType: string;
  allergies: string[];
  conditions: string[];
  medications: string[];
  organDonor: boolean;
  emergencyNotes: string;
  primaryPhysician: string;
  emergencyContactSummary: string;
  shareOnSosConsent: boolean;
  qrVisibleConsent: boolean;
}

export interface AlertNotification {
  id: string;
  title: string;
  category: "disaster" | "safety" | "circle" | "system";
  severity: "critical" | "warning" | "info" | "safe";
  timeAgo: string;
  body: string;
  region?: string;
  source?: string;
  read: boolean;
  actionLabel?: string;
  actionHref?: string;
}

export interface CopilotMessage {
  id: string;
  sender: "user" | "assistant";
  content: string;
  timestamp: string;
  language: LanguageCode;
  quickActions?: Array<{ label: string; href?: string; prompt?: string }>;
  note?: string;
}

export interface ResponderIncident {
  id: string;
  severity: "CRITICAL" | "HIGH" | "MEDIUM";
  type: string;
  location: string;
  subjectName: string;
  elapsedLabel: string;
  summary: string;
  assignedUnit?: string;
  eta?: string;
  coordinates: string;
  status: "queued" | "assigned" | "resolved";
}

export interface ModerationQueueItem {
  id: string;
  type: string;
  region: string;
  status: "Dispatched" | "Approved" | "Verified" | "Pending Review" | "Flagged";
  updatedAt: string;
}

export interface AnalyticsPoint {
  day: string;
  safetyScore: number;
  checkIns: number;
  hazardsAvoided: number;
}

export interface PreparednessItem {
  id: string;
  title: string;
  description: string;
  category: "Emergency" | "Digital" | "Medical" | "Home";
  completed: boolean;
}
