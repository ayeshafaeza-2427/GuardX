import '../models/check_in.dart';
import '../models/trip.dart';
import '../mock/mock_data.dart';

class SafetyRepository {
  List<SafetyCheckIn> _checkIns = List.from(MockData.checkIns);
  List<Trip> _trips = List.from(MockData.trips);

  Future<List<SafetyCheckIn>> getCheckIns() async {
    await Future.delayed(const Duration(milliseconds: 150));
    return _checkIns;
  }

  Future<void> addCheckIn(SafetyCheckIn checkIn) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _checkIns.insert(0, checkIn);
  }

  Future<List<Trip>> getTrips() async {
    await Future.delayed(const Duration(milliseconds: 150));
    return _trips;
  }

  Future<void> startTrip(Trip trip) async {
    await Future.delayed(const Duration(milliseconds: 200));
    _trips.insert(0, trip);
  }
}
