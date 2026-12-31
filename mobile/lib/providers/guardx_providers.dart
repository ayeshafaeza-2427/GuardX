import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../models/guardx_models.dart';
import 'auth_provider.dart';

List<Map<String, dynamic>> _asMapList(dynamic raw) {
  if (raw is! List) return const [];
  return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
}

/// Converts any exception into a friendly message (never raw Dio/stacktrace dumps).
String friendlyError(Object err, [String fallback = 'Please check your connection and try again.']) {
  if (err is DioException) {
    return formatApiError(err, fallback: fallback);
  }
  return fallback;
}

/// Dynamic AI Safety Score (public baseline when signed out, personalized when signed in).
final riskScoreProvider = FutureProvider.autoDispose<RiskScoreModel>((ref) async {
  ref.watch(authControllerProvider.select((s) => s.user?.id));
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/risk/current');
  return RiskScoreModel.fromJson(Map<String, dynamic>.from(res.data as Map));
});

/// Public Community Safety Reports feed.
final incidentsProvider = FutureProvider.autoDispose<List<IncidentModel>>((ref) async {
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/incidents');
  return _asMapList(res.data).map(IncidentModel.fromJson).toList();
});

/// Nearby safety resources (hospitals, police, transit, shelters).
final mapResourcesProvider = FutureProvider.autoDispose<List<MapResourceModel>>((ref) async {
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/maps/resources');
  final data = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : const <String, dynamic>{};
  return _asMapList(data['resources']).map(MapResourceModel.fromJson).toList();
});

/// Live Open-Meteo weather advisory (honestly reports unavailable on network failure).
final weatherAlertProvider = FutureProvider.autoDispose<WeatherAlertModel>((ref) async {
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/alerts/weather');
  return WeatherAlertModel.fromJson(Map<String, dynamic>.from(res.data as Map));
});

/// Active disaster advisories from backend DB.
final disasterAlertsProvider = FutureProvider.autoDispose<List<DisasterAlertModel>>((ref) async {
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/alerts');
  return _asMapList(res.data).map(DisasterAlertModel.fromJson).toList();
});

/// Emergency Contacts (auth-only; returns empty list when guest).
final contactsProvider = FutureProvider.autoDispose<List<ContactModel>>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return const [];
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/contacts');
  return _asMapList(res.data).map(ContactModel.fromJson).toList();
});

/// Active SOS Event (auth-only).
final activeSosProvider = FutureProvider.autoDispose<SosEventModel?>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return null;
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/sos/active');
  if (res.data == null) return null;
  return SosEventModel.fromJson(Map<String, dynamic>.from(res.data as Map));
});

/// SOS Event History (auth-only).
final sosHistoryProvider = FutureProvider.autoDispose<List<SosEventModel>>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return const [];
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/sos/history');
  return _asMapList(res.data).map(SosEventModel.fromJson).toList();
});

/// Active/past Live Location Shares (auth-only).
final locationSharesProvider = FutureProvider.autoDispose<List<LocationShareModel>>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return const [];
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/locations/share');
  return _asMapList(res.data).map(LocationShareModel.fromJson).toList();
});

/// Safety Check-Ins (auth-only).
final checkInsProvider = FutureProvider.autoDispose<List<CheckInModel>>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return const [];
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/check-ins');
  return _asMapList(res.data).map(CheckInModel.fromJson).toList();
});

/// Family Safety Groups (auth-only).
final familyCirclesProvider = FutureProvider.autoDispose<List<FamilyCircleModel>>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return const [];
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/circles/family');
  return _asMapList(res.data).map(FamilyCircleModel.fromJson).toList();
});

/// Evidence Vault items (auth-only).
final evidenceProvider = FutureProvider.autoDispose<List<EvidenceModel>>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return const [];
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/evidence');
  return _asMapList(res.data).map(EvidenceModel.fromJson).toList();
});

/// Safety Digital Twin profile (auth-only, nullable if not created yet).
final digitalTwinProvider = FutureProvider.autoDispose<DigitalTwinModel?>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return null;
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/digital-twin');
  if (res.data == null) return null;
  return DigitalTwinModel.fromJson(Map<String, dynamic>.from(res.data as Map));
});

/// Journey Tracking history (auth-only).
final journeysProvider = FutureProvider.autoDispose<List<JourneyModel>>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return const [];
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/journeys');
  return _asMapList(res.data).map(JourneyModel.fromJson).toList();
});

/// Emergency Medical Profile (auth-only).
final medicalProfileProvider = FutureProvider.autoDispose<MedicalProfileModel?>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return null;
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/users/me/medical');
  if (res.data == null) return null;
  return MedicalProfileModel.fromJson(Map<String, dynamic>.from(res.data as Map));
});

/// Safety Analytics Trend (auth-only).
final analyticsTrendProvider = FutureProvider.autoDispose<AnalyticsTrendModel?>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return null;
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/analytics/trend', queryParameters: {'days': 14});
  return AnalyticsTrendModel.fromJson(Map<String, dynamic>.from(res.data as Map));
});

/// Copilot conversations (auth-only).
final copilotConversationsProvider = FutureProvider.autoDispose<List<CopilotConversationModel>>((ref) async {
  final authed = ref.watch(authControllerProvider.select((s) => s.isAuthenticated));
  if (!authed) return const [];
  final dio = ref.watch(apiClientProvider);
  final res = await dio.get('/copilot/conversations');
  return _asMapList(res.data).map(CopilotConversationModel.fromJson).toList();
});
