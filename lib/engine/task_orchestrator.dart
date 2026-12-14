import '../services/native_ride_service.dart';

class TaskOrchestrator {
  TaskOrchestrator(this._nativeRideService);

  final NativeRideService _nativeRideService;

  Future<bool> isProviderAvailable(String provider) =>
      _nativeRideService.isProviderAvailable(provider);

  Future<void> handoffToProvider(String provider, String destination) {
    return _nativeRideService.launchProviderRide(provider, destination);
  }
}
