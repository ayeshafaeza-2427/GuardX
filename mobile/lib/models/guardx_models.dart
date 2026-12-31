import 'package:intl/intl.dart';

/// Helper formatting utilities so raw timestamps/nulls never leak into UI.
String formatFriendlyTime(String? iso) {
  if (iso == null || iso.isEmpty) return 'Just now';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return 'Recently';
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 60 && diff.inSeconds >= 0) return 'Just now';
  if (diff.inMinutes < 60 && diff.inMinutes >= 0) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24 && diff.inHours >= 0) return '${diff.inHours}h ago';
  if (diff.inDays < 7 && diff.inDays >= 0) return '${diff.inDays}d ago';
  return DateFormat('MMM d, h:mm a').format(dt);
}

String formatClockTime(String? iso) {
  if (iso == null || iso.isEmpty) return '—';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '—';
  return DateFormat('MMM d · h:mm a').format(dt);
}

String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
}

String _str(dynamic v, [String fallback = '']) => v == null ? fallback : v.toString();
int _int(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

double? _dblOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

bool _bool(dynamic v, [bool fallback = false]) {
  if (v is bool) return v;
  return fallback;
}

List<String> _strList(dynamic v) {
  if (v is List) return v.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
  return const [];
}

class UserModel {
  const UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    this.phone,
    required this.role,
    required this.preferredLanguage,
    required this.safetyMode,
    this.homeCity,
    this.isVerified = false,
    this.createdAt,
  });

  final String id;
  final String email;
  final String fullName;
  final String? phone;
  final String role;
  final String preferredLanguage;
  final String safetyMode;
  final String? homeCity;
  final bool isVerified;
  final String? createdAt;

  String get firstName {
    final clean = fullName.trim();
    if (clean.isEmpty) return 'GuardX User';
    return clean.split(RegExp(r'\s+')).first;
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'GX';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: _str(j['id']),
        email: _str(j['email']),
        fullName: _str(j['full_name'], _str(j['email'], 'GuardX User')),
        phone: j['phone']?.toString(),
        role: _str(j['role'], 'user'),
        preferredLanguage: _str(j['preferred_language'], 'en'),
        safetyMode: _str(j['safety_mode'], 'standard'),
        homeCity: j['home_city']?.toString(),
        isVerified: _bool(j['is_verified']),
        createdAt: j['created_at']?.toString(),
      );
}

class RiskFactorModel {
  const RiskFactorModel({
    required this.id,
    required this.label,
    required this.status,
    required this.impact,
    required this.weight,
    required this.source,
    required this.explanation,
  });

  final String id;
  final String label;
  final String status;
  final String impact;
  final int weight;
  final String source;
  final String explanation;

  factory RiskFactorModel.fromJson(Map<String, dynamic> j) => RiskFactorModel(
        id: _str(j['id']),
        label: _str(j['label'], 'Safety Factor'),
        status: _str(j['status'], 'Active'),
        impact: _str(j['impact'], 'neutral'),
        weight: _int(j['weight']),
        source: _str(j['source'], 'baseline'),
        explanation: _str(j['explanation']),
      );
}

class RiskScoreModel {
  const RiskScoreModel({
    required this.score,
    required this.riskLevel,
    required this.confidencePercent,
    required this.dataMode,
    required this.dataSources,
    required this.nearbyIncidentCount,
    required this.recommendations,
    required this.factors,
    required this.disclaimer,
    required this.updatedAt,
  });

  final int score;
  final String riskLevel;
  final int confidencePercent;
  final String dataMode;
  final List<String> dataSources;
  final int nearbyIncidentCount;
  final List<String> recommendations;
  final List<RiskFactorModel> factors;
  final String disclaimer;
  final String updatedAt;

  factory RiskScoreModel.fromJson(Map<String, dynamic> j) => RiskScoreModel(
        score: _int(j['score'], 75),
        riskLevel: _str(j['risk_level'], 'Moderate'),
        confidencePercent: _int(j['confidence_percent'], 40),
        dataMode: _str(j['data_mode'], 'baseline-estimated'),
        dataSources: _strList(j['data_sources']),
        nearbyIncidentCount: _int(j['nearby_incident_count']),
        recommendations: _strList(j['recommendations']),
        factors: (j['factors'] is List ? j['factors'] as List : const [])
            .whereType<Map>()
            .map((e) => RiskFactorModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        disclaimer: _str(
          j['disclaimer'],
          'Decision support only. Always call local emergency services for immediate danger.',
        ),
        updatedAt: _str(j['updated_at']),
      );
}

class IncidentModel {
  const IncidentModel({
    required this.id,
    required this.title,
    required this.locationLabel,
    required this.category,
    required this.severity,
    required this.description,
    required this.reporterLabel,
    required this.verifiedCount,
    required this.moderationStatus,
    required this.userHasVerified,
    required this.createdAt,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String title;
  final String locationLabel;
  final String category;
  final String severity;
  final String description;
  final String reporterLabel;
  final int verifiedCount;
  final String moderationStatus;
  final bool userHasVerified;
  final String createdAt;
  final double? latitude;
  final double? longitude;

  factory IncidentModel.fromJson(Map<String, dynamic> j) => IncidentModel(
        id: _str(j['id']),
        title: _str(j['title'], 'Safety Report'),
        locationLabel: _str(j['location_label'], 'Unspecified location'),
        category: _str(j['category'], 'other'),
        severity: _str(j['severity'], 'Moderate'),
        description: _str(j['description']),
        reporterLabel: _str(j['reporter_label'], 'Community Member'),
        verifiedCount: _int(j['verified_count']),
        moderationStatus: _str(j['moderation_status'], 'unverified'),
        userHasVerified: _bool(j['user_has_verified']),
        createdAt: _str(j['created_at']),
        latitude: _dblOrNull(j['latitude']),
        longitude: _dblOrNull(j['longitude']),
      );
}

class ContactModel {
  const ContactModel({
    required this.id,
    required this.name,
    required this.relationship,
    required this.phone,
    this.email,
    required this.priority,
    required this.smsEnabled,
    required this.pushEnabled,
    this.isVerified = false,
  });

  final String id;
  final String name;
  final String relationship;
  final String phone;
  final String? email;
  final int priority;
  final bool smsEnabled;
  final bool pushEnabled;
  final bool isVerified;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'CT';
    if (parts.length == 1) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory ContactModel.fromJson(Map<String, dynamic> j) => ContactModel(
        id: _str(j['id']),
        name: _str(j['name'], 'Contact'),
        relationship: _str(j['relationship_label'], _str(j['relationship'], 'Trusted Contact')),
        phone: _str(j['phone']),
        email: j['email']?.toString(),
        priority: _int(j['priority'], 1),
        smsEnabled: _bool(j['sms_enabled'], true),
        pushEnabled: _bool(j['push_enabled'], true),
        isVerified: _bool(j['is_verified']),
      );
}

class SosNotificationModel {
  const SosNotificationModel({
    required this.id,
    required this.layer,
    required this.recipientLabel,
    required this.channel,
    required this.providerName,
    required this.deliveryStatus,
    required this.providerMessage,
    required this.isSimulated,
    this.sentAt,
  });

  final String id;
  final int layer;
  final String recipientLabel;
  final String channel;
  final String providerName;
  final String deliveryStatus;
  final String providerMessage;
  final bool isSimulated;
  final String? sentAt;

  factory SosNotificationModel.fromJson(Map<String, dynamic> j) => SosNotificationModel(
        id: _str(j['id']),
        layer: _int(j['layer'], 1),
        recipientLabel: _str(j['recipient_label'], 'Contact'),
        channel: _str(j['channel'], 'sms'),
        providerName: _str(j['provider_name'], 'simulated'),
        deliveryStatus: _str(j['delivery_status'], 'simulated'),
        providerMessage: _str(j['provider_message']),
        isSimulated: _bool(j['is_simulated'], true),
        sentAt: j['sent_at']?.toString(),
      );
}

class SosEventModel {
  const SosEventModel({
    required this.id,
    required this.mode,
    required this.status,
    required this.isSimulated,
    required this.locationPermissionGranted,
    this.latitude,
    this.longitude,
    this.locationLabel,
    this.triggerNotes,
    this.resolutionNotes,
    this.shareUrl,
    this.shareExpiresAt,
    required this.createdAt,
    this.cancelledAt,
    this.resolvedAt,
    this.notifications = const [],
  });

  final String id;
  final String mode;
  final String status;
  final bool isSimulated;
  final bool locationPermissionGranted;
  final double? latitude;
  final double? longitude;
  final String? locationLabel;
  final String? triggerNotes;
  final String? resolutionNotes;
  final String? shareUrl;
  final String? shareExpiresAt;
  final String createdAt;
  final String? cancelledAt;
  final String? resolvedAt;
  final List<SosNotificationModel> notifications;

  bool get isActive => status.toLowerCase() == 'active';

  factory SosEventModel.fromJson(Map<String, dynamic> j) => SosEventModel(
        id: _str(j['id']),
        mode: _str(j['mode'], 'standard'),
        status: _str(j['status'], 'active'),
        isSimulated: _bool(j['is_simulated'], true),
        locationPermissionGranted: _bool(j['location_permission_granted']),
        latitude: _dblOrNull(j['latitude']),
        longitude: _dblOrNull(j['longitude']),
        locationLabel: j['location_label']?.toString(),
        triggerNotes: j['trigger_notes']?.toString(),
        resolutionNotes: j['resolution_notes']?.toString(),
        shareUrl: j['share_url']?.toString(),
        shareExpiresAt: j['share_expires_at']?.toString(),
        createdAt: _str(j['created_at']),
        cancelledAt: j['cancelled_at']?.toString(),
        resolvedAt: j['resolved_at']?.toString(),
        notifications: (j['notifications'] is List ? j['notifications'] as List : const [])
            .whereType<Map>()
            .map((e) => SosNotificationModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class LocationShareModel {
  const LocationShareModel({
    required this.id,
    required this.recipientLabel,
    required this.permissionGranted,
    this.lastLatitude,
    this.lastLongitude,
    this.lastLocationAt,
    required this.expiresAt,
    required this.revoked,
    required this.isActive,
    this.shareToken,
    this.sharePath,
    required this.createdAt,
  });

  final String id;
  final String recipientLabel;
  final bool permissionGranted;
  final double? lastLatitude;
  final double? lastLongitude;
  final String? lastLocationAt;
  final String expiresAt;
  final bool revoked;
  final bool isActive;
  final String? shareToken;
  final String? sharePath;
  final String createdAt;

  factory LocationShareModel.fromJson(Map<String, dynamic> j) => LocationShareModel(
        id: _str(j['id']),
        recipientLabel: _str(j['recipient_label'], 'Trusted Recipient'),
        permissionGranted: _bool(j['permission_granted']),
        lastLatitude: _dblOrNull(j['last_latitude']),
        lastLongitude: _dblOrNull(j['last_longitude']),
        lastLocationAt: j['last_location_at']?.toString(),
        expiresAt: _str(j['expires_at']),
        revoked: _bool(j['revoked']),
        isActive: _bool(j['is_active']),
        shareToken: j['share_token']?.toString(),
        sharePath: j['share_path']?.toString(),
        createdAt: _str(j['created_at']),
      );
}

class CopilotMessageModel {
  const CopilotMessageModel({
    required this.id,
    required this.sender,
    required this.content,
    required this.provider,
    required this.usedFallback,
    required this.createdAt,
  });

  final String id;
  final String sender;
  final String content;
  final String provider;
  final bool usedFallback;
  final String createdAt;

  bool get isUser => sender.toLowerCase() == 'user';

  factory CopilotMessageModel.fromJson(Map<String, dynamic> j) {
    final meta = j['metadata'] is Map ? Map<String, dynamic>.from(j['metadata'] as Map) : const <String, dynamic>{};
    final provider = _str(j['provider'], 'guardx');
    final usedFallback = _bool(
      meta['used_fallback'],
      provider.toLowerCase().contains('fallback') || provider.toLowerCase().contains('offline'),
    );
    return CopilotMessageModel(
      id: _str(j['id']),
      sender: _str(j['sender'], 'assistant'),
      content: _str(j['content']),
      provider: provider,
      usedFallback: usedFallback,
      createdAt: _str(j['created_at']),
    );
  }
}

class CopilotConversationModel {
  const CopilotConversationModel({
    required this.id,
    required this.title,
    required this.language,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String language;
  final String updatedAt;

  factory CopilotConversationModel.fromJson(Map<String, dynamic> j) => CopilotConversationModel(
        id: _str(j['id']),
        title: _str(j['title'], 'Safety Conversation'),
        language: _str(j['language'], 'en'),
        updatedAt: _str(j['updated_at']),
      );
}

class SafeRouteOptionModel {
  const SafeRouteOptionModel({
    required this.id,
    required this.name,
    this.badge,
    required this.mode,
    required this.estimatedSafetyScore,
    required this.riskLevel,
    required this.distanceKm,
    required this.durationMin,
    required this.nearbyHazardsCount,
    required this.description,
  });

  final String id;
  final String name;
  final String? badge;
  final String mode;
  final int estimatedSafetyScore;
  final String riskLevel;
  final double distanceKm;
  final int durationMin;
  final int nearbyHazardsCount;
  final String description;

  factory SafeRouteOptionModel.fromJson(Map<String, dynamic> j) => SafeRouteOptionModel(
        id: _str(j['id']),
        name: _str(j['name'], 'Route Option'),
        badge: j['badge']?.toString(),
        mode: _str(j['mode'], 'balanced'),
        estimatedSafetyScore: _int(j['estimated_safety_score'], 75),
        riskLevel: _str(j['risk_level'], 'Moderate Estimated Risk'),
        distanceKm: _dblOrNull(j['distance_km']) ?? 0.0,
        durationMin: _int(j['duration_min'], 10),
        nearbyHazardsCount: _int(j['nearby_hazards_count']),
        description: _str(j['description']),
      );
}

class SafeRouteComparisonModel {
  const SafeRouteComparisonModel({
    required this.originLabel,
    required this.destinationLabel,
    required this.dataSource,
    required this.geocodedIncidentsEvaluated,
    required this.routes,
    required this.disclaimer,
  });

  final String originLabel;
  final String destinationLabel;
  final String dataSource;
  final int geocodedIncidentsEvaluated;
  final List<SafeRouteOptionModel> routes;
  final String disclaimer;

  factory SafeRouteComparisonModel.fromJson(Map<String, dynamic> j) => SafeRouteComparisonModel(
        originLabel: _str(j['origin_label'], 'Origin'),
        destinationLabel: _str(j['destination_label'], 'Destination'),
        dataSource: _str(j['data_source'], 'baseline-estimated'),
        geocodedIncidentsEvaluated: _int(j['geocoded_incidents_evaluated']),
        routes: (j['routes'] is List ? j['routes'] as List : const [])
            .whereType<Map>()
            .map((e) => SafeRouteOptionModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        disclaimer: _str(
          j['disclaimer'],
          'Estimated safety information only. GuardX never guarantees that any route is safe.',
        ),
      );
}

class EvidenceModel {
  const EvidenceModel({
    required this.id,
    required this.title,
    required this.mediaType,
    required this.originalFilename,
    required this.contentType,
    required this.sizeBytes,
    this.notes,
    required this.sha256Hash,
    required this.isEncrypted,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String mediaType;
  final String originalFilename;
  final String contentType;
  final int sizeBytes;
  final String? notes;
  final String sha256Hash;
  final bool isEncrypted;
  final String createdAt;

  factory EvidenceModel.fromJson(Map<String, dynamic> j) => EvidenceModel(
        id: _str(j['id']),
        title: _str(j['title'], 'Evidence Item'),
        mediaType: _str(j['media_type'], 'document'),
        originalFilename: _str(j['original_filename'], 'file'),
        contentType: _str(j['content_type'], 'application/octet-stream'),
        sizeBytes: _int(j['size_bytes']),
        notes: j['notes']?.toString(),
        sha256Hash: _str(j['sha256_hash']),
        isEncrypted: _bool(j['is_encrypted'], true),
        createdAt: _str(j['created_at']),
      );
}

class FamilyMemberModel {
  const FamilyMemberModel({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.memberRole,
    required this.shareLiveLocation,
  });

  final String userId;
  final String fullName;
  final String email;
  final String memberRole;
  final bool shareLiveLocation;

  factory FamilyMemberModel.fromJson(Map<String, dynamic> j) => FamilyMemberModel(
        userId: _str(j['user_id']),
        fullName: _str(j['full_name'], 'Member'),
        email: _str(j['email']),
        memberRole: _str(j['member_role'], 'member'),
        shareLiveLocation: _bool(j['share_live_location']),
      );
}

class FamilyInviteModel {
  const FamilyInviteModel({
    required this.id,
    required this.inviteeEmail,
    required this.inviteCode,
    required this.expiresAt,
    required this.status,
  });

  final String id;
  final String inviteeEmail;
  final String inviteCode;
  final String expiresAt;
  final String status;

  factory FamilyInviteModel.fromJson(Map<String, dynamic> j) => FamilyInviteModel(
        id: _str(j['id']),
        inviteeEmail: _str(j['invitee_email']),
        inviteCode: _str(j['invite_code']),
        expiresAt: _str(j['expires_at']),
        status: _str(j['status'], 'pending'),
      );
}

class FamilyCircleModel {
  const FamilyCircleModel({
    required this.id,
    required this.name,
    required this.circleType,
    required this.ownerId,
    required this.members,
    required this.pendingInvites,
  });

  final String id;
  final String name;
  final String circleType;
  final String ownerId;
  final List<FamilyMemberModel> members;
  final List<FamilyInviteModel> pendingInvites;

  factory FamilyCircleModel.fromJson(Map<String, dynamic> j) => FamilyCircleModel(
        id: _str(j['id']),
        name: _str(j['name'], 'Safety Circle'),
        circleType: _str(j['circle_type'], 'family'),
        ownerId: _str(j['owner_id']),
        members: (j['members'] is List ? j['members'] as List : const [])
            .whereType<Map>()
            .map((e) => FamilyMemberModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        pendingInvites: (j['pending_invites'] is List ? j['pending_invites'] as List : const [])
            .whereType<Map>()
            .map((e) => FamilyInviteModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class CheckInModel {
  const CheckInModel({
    required this.id,
    required this.title,
    required this.destination,
    required this.reminderAt,
    required this.escalationAt,
    required this.graceMinutes,
    required this.status,
    required this.isOverdue,
  });

  final String id;
  final String title;
  final String destination;
  final String reminderAt;
  final String escalationAt;
  final int graceMinutes;
  final String status;
  final bool isOverdue;

  factory CheckInModel.fromJson(Map<String, dynamic> j) => CheckInModel(
        id: _str(j['id']),
        title: _str(j['title'], 'Safety Check-In'),
        destination: _str(j['destination']),
        reminderAt: _str(j['reminder_at']),
        escalationAt: _str(j['escalation_at']),
        graceMinutes: _int(j['grace_minutes'], 10),
        status: _str(j['status'], 'scheduled'),
        isOverdue: _bool(j['is_overdue']),
      );
}

class DigitalTwinModel {
  const DigitalTwinModel({
    required this.id,
    required this.consentGranted,
    required this.commuteMode,
    required this.typicalTravelWindow,
    required this.travelSoloFrequency,
    required this.emergencyReadinessLevel,
    this.homeSafeZoneLabel,
    this.notes,
    required this.recommendations,
    required this.updatedAt,
  });

  final String id;
  final bool consentGranted;
  final String commuteMode;
  final String typicalTravelWindow;
  final String travelSoloFrequency;
  final String emergencyReadinessLevel;
  final String? homeSafeZoneLabel;
  final String? notes;
  final List<String> recommendations;
  final String updatedAt;

  factory DigitalTwinModel.fromJson(Map<String, dynamic> j) => DigitalTwinModel(
        id: _str(j['id']),
        consentGranted: _bool(j['consent_granted']),
        commuteMode: _str(j['commute_mode'], 'walking'),
        typicalTravelWindow: _str(j['typical_travel_window'], 'evening'),
        travelSoloFrequency: _str(j['travel_solo_frequency'], 'often'),
        emergencyReadinessLevel: _str(j['emergency_readiness_level'], 'moderate'),
        homeSafeZoneLabel: j['home_safe_zone_label']?.toString(),
        notes: j['notes']?.toString(),
        recommendations: _strList(j['recommendations']),
        updatedAt: _str(j['updated_at']),
      );
}

class WeatherAlertModel {
  const WeatherAlertModel({
    required this.available,
    required this.source,
    this.temperatureC,
    this.windSpeedKmh,
    this.precipitationMm,
    required this.severity,
    required this.advisory,
    required this.fetchedAt,
  });

  final bool available;
  final String source;
  final double? temperatureC;
  final double? windSpeedKmh;
  final double? precipitationMm;
  final String severity;
  final String advisory;
  final String fetchedAt;

  factory WeatherAlertModel.fromJson(Map<String, dynamic> j) => WeatherAlertModel(
        available: _bool(j['available']),
        source: _str(j['source'], 'open-meteo-unavailable'),
        temperatureC: _dblOrNull(j['temperature_c']),
        windSpeedKmh: _dblOrNull(j['wind_speed_kmh']),
        precipitationMm: _dblOrNull(j['precipitation_mm']),
        severity: _str(j['severity'], 'info'),
        advisory: _str(j['advisory'], 'Weather service unavailable.'),
        fetchedAt: _str(j['fetched_at']),
      );
}

class DisasterAlertModel {
  const DisasterAlertModel({
    required this.id,
    required this.title,
    required this.region,
    required this.severity,
    required this.summary,
    required this.source,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String region;
  final String severity;
  final String summary;
  final String source;
  final String createdAt;

  factory DisasterAlertModel.fromJson(Map<String, dynamic> j) => DisasterAlertModel(
        id: _str(j['id']),
        title: _str(j['title'], 'Safety Advisory'),
        region: _str(j['region'], 'Regional'),
        severity: _str(j['severity'], 'info'),
        summary: _str(j['summary']),
        source: _str(j['source'], 'GuardX'),
        createdAt: _str(j['created_at']),
      );
}

class JourneyModel {
  const JourneyModel({
    required this.id,
    required this.status,
    required this.deviationDetected,
    this.startedAt,
    this.completedAt,
    required this.pointsCount,
    this.lastLat,
    this.lastLng,
  });

  final String id;
  final String status;
  final bool deviationDetected;
  final String? startedAt;
  final String? completedAt;
  final int pointsCount;
  final double? lastLat;
  final double? lastLng;

  bool get isActive => status.toLowerCase() == 'active';

  factory JourneyModel.fromJson(Map<String, dynamic> j) {
    final pt = j['last_point'] is Map ? Map<String, dynamic>.from(j['last_point'] as Map) : null;
    return JourneyModel(
      id: _str(j['id']),
      status: _str(j['status'], 'active'),
      deviationDetected: _bool(j['deviation_detected']),
      startedAt: j['started_at']?.toString(),
      completedAt: j['completed_at']?.toString(),
      pointsCount: _int(j['points_count']),
      lastLat: pt != null ? _dblOrNull(pt['lat']) : null,
      lastLng: pt != null ? _dblOrNull(pt['lng']) : null,
    );
  }
}

class MedicalProfileModel {
  const MedicalProfileModel({
    required this.fullName,
    this.bloodType,
    required this.allergies,
    required this.conditions,
    required this.medications,
    required this.organDonor,
    required this.emergencyNotes,
    required this.primaryPhysician,
    required this.shareOnSosConsent,
    required this.qrVisibleConsent,
  });

  final String fullName;
  final String? bloodType;
  final List<String> allergies;
  final List<String> conditions;
  final List<String> medications;
  final bool organDonor;
  final String emergencyNotes;
  final String primaryPhysician;
  final bool shareOnSosConsent;
  final bool qrVisibleConsent;

  factory MedicalProfileModel.fromJson(Map<String, dynamic> j) => MedicalProfileModel(
        fullName: _str(j['full_name'], 'GuardX User'),
        bloodType: j['blood_type']?.toString(),
        allergies: _strList(j['allergies']),
        conditions: _strList(j['conditions']),
        medications: _strList(j['medications']),
        organDonor: _bool(j['organ_donor']),
        emergencyNotes: _str(j['emergency_notes']),
        primaryPhysician: _str(j['primary_physician']),
        shareOnSosConsent: _bool(j['share_on_sos_consent']),
        qrVisibleConsent: _bool(j['qr_visible_consent']),
      );
}

class MapResourceModel {
  const MapResourceModel({
    required this.id,
    required this.name,
    required this.type,
    required this.latitude,
    required this.longitude,
    required this.open24x7,
    this.phone,
    this.distanceMeters,
  });

  final String id;
  final String name;
  final String type;
  final double latitude;
  final double longitude;
  final bool open24x7;
  final String? phone;
  final int? distanceMeters;

  factory MapResourceModel.fromJson(Map<String, dynamic> j) => MapResourceModel(
        id: _str(j['id']),
        name: _str(j['name'], 'Safety Resource'),
        type: _str(j['type'], 'shelter'),
        latitude: _dblOrNull(j['latitude']) ?? 0.0,
        longitude: _dblOrNull(j['longitude']) ?? 0.0,
        open24x7: _bool(j['open_24x7'], true),
        phone: j['phone']?.toString(),
        distanceMeters: j['distance_meters'] == null ? null : _int(j['distance_meters']),
      );
}

class AnalyticsPointModel {
  const AnalyticsPointModel({
    required this.date,
    required this.reports,
    required this.sosEvents,
    required this.checkins,
    required this.journeys,
  });

  final String date;
  final int reports;
  final int sosEvents;
  final int checkins;
  final int journeys;

  factory AnalyticsPointModel.fromJson(Map<String, dynamic> j) => AnalyticsPointModel(
        date: _str(j['date']),
        reports: _int(j['reports']),
        sosEvents: _int(j['sos_events']),
        checkins: _int(j['checkins']),
        journeys: _int(j['journeys']),
      );
}

class AnalyticsTrendModel {
  const AnalyticsTrendModel({
    required this.source,
    required this.days,
    required this.totalReports,
    required this.totalSosEvents,
    required this.totalCheckins,
    required this.totalJourneys,
    required this.series,
  });

  final String source;
  final int days;
  final int totalReports;
  final int totalSosEvents;
  final int totalCheckins;
  final int totalJourneys;
  final List<AnalyticsPointModel> series;

  factory AnalyticsTrendModel.fromJson(Map<String, dynamic> j) {
    final s = j['summary'] is Map ? Map<String, dynamic>.from(j['summary'] as Map) : const <String, dynamic>{};
    return AnalyticsTrendModel(
      source: _str(j['source'], 'real-db-aggregation'),
      days: _int(j['days'], 14),
      totalReports: _int(s['total_reports']),
      totalSosEvents: _int(s['total_sos_events']),
      totalCheckins: _int(s['total_checkins']),
      totalJourneys: _int(s['total_journeys']),
      series: (j['series'] is List ? j['series'] as List : const [])
          .whereType<Map>()
          .map((e) => AnalyticsPointModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
