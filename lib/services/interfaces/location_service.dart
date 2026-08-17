import '../../models/location_event.dart';

abstract class LocationService {
  Future<LocationEvent> getCurrentLocation();
  Stream<LocationEvent> getLocationStream();
  Future<bool> requestPermissions();
}
