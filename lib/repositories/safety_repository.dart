import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/check_in.dart';
import '../models/trip.dart';
import '../mock/mock_data.dart';

class SafetyRepository {
  static const String _checkInsKey = 'resq_safety_checkins';
  static const String _tripsKey = 'resq_safety_trips';

  List<SafetyCheckIn>? _cachedCheckIns;
  List<Trip>? _cachedTrips;

  Future<List<SafetyCheckIn>> getCheckIns() async {
    if (_cachedCheckIns != null) {
      return List.from(_cachedCheckIns!);
    }

    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_checkInsKey);

    if (list != null && list.isNotEmpty) {
      final List<SafetyCheckIn> loaded = [];
      for (final item in list) {
        try {
          final decoded = jsonDecode(item);
          if (decoded is Map<String, dynamic>) {
            loaded.add(SafetyCheckIn.fromJson(decoded));
          }
        } catch (_) {}
      }
      _cachedCheckIns = loaded;
      return List.from(loaded);
    }

    _cachedCheckIns = List.from(MockData.checkIns);
    await _saveCheckInsToPrefs(_cachedCheckIns!);
    return List.from(_cachedCheckIns!);
  }

  Future<void> addCheckIn(SafetyCheckIn checkIn) async {
    final list = await getCheckIns();
    list.insert(0, checkIn);
    _cachedCheckIns = list;
    await _saveCheckInsToPrefs(list);
  }

  Future<void> updateCheckIn(SafetyCheckIn checkIn) async {
    final list = await getCheckIns();
    final index = list.indexWhere((c) => c.id == checkIn.id);
    if (index != -1) {
      list[index] = checkIn;
      _cachedCheckIns = list;
      await _saveCheckInsToPrefs(list);
    }
  }

  Future<List<Trip>> getTrips() async {
    if (_cachedTrips != null) {
      return List.from(_cachedTrips!);
    }

    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_tripsKey);

    if (list != null && list.isNotEmpty) {
      final List<Trip> loaded = [];
      for (final item in list) {
        try {
          final decoded = jsonDecode(item);
          if (decoded is Map<String, dynamic>) {
            loaded.add(Trip.fromJson(decoded));
          }
        } catch (_) {}
      }
      _cachedTrips = loaded;
      return List.from(loaded);
    }

    _cachedTrips = List.from(MockData.trips);
    await _saveTripsToPrefs(_cachedTrips!);
    return List.from(_cachedTrips!);
  }

  Future<void> startTrip(Trip trip) async {
    final list = await getTrips();
    list.insert(0, trip);
    _cachedTrips = list;
    await _saveTripsToPrefs(list);
  }

  Future<void> updateTrip(Trip trip) async {
    final list = await getTrips();
    final index = list.indexWhere((t) => t.id == trip.id);
    if (index != -1) {
      list[index] = trip;
      _cachedTrips = list;
      await _saveTripsToPrefs(list);
    }
  }

  Future<void> _saveCheckInsToPrefs(List<SafetyCheckIn> list) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = list.map((c) => jsonEncode(c.toJson())).toList();
    await prefs.setStringList(_checkInsKey, encoded);
  }

  Future<void> _saveTripsToPrefs(List<Trip> list) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = list.map((t) => jsonEncode(t.toJson())).toList();
    await prefs.setStringList(_tripsKey, encoded);
  }
}
