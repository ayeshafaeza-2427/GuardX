import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/location_event.dart';
import '../services/interfaces/location_service.dart';
import '../services/mock/mock_location_service.dart';

final locationServiceProvider =
    Provider<LocationService>((ref) => MockLocationService());

final currentLocationProvider = FutureProvider<LocationEvent>((ref) async {
  final service = ref.watch(locationServiceProvider);
  return await service.getCurrentLocation();
});

final locationStreamProvider = StreamProvider<LocationEvent>((ref) {
  final service = ref.watch(locationServiceProvider);
  return service.getLocationStream();
});
