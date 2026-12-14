import '../models/ride_option.dart';
import '../services/native_ride_service.dart';

abstract interface class RideProvider {
  String get id;
  Future<bool> isAvailable();
  Future<void> handoff(String destination);
  Future<List<RideOption>> getFareQuotes(String destination);
}

class UberRideProvider implements RideProvider {
  UberRideProvider(this._nativeRideService);

  final NativeRideService _nativeRideService;

  @override
  String get id => 'uber';

  @override
  Future<bool> isAvailable() => _nativeRideService.isUberAvailable();

  @override
  Future<void> handoff(String destination) {
    return _nativeRideService.launchUberRide(destination);
  }

  @override
  Future<List<RideOption>> getFareQuotes(String destination) async {
    return const [];
  }
}

class UnsupportedRideProvider implements RideProvider {
  UnsupportedRideProvider(this.id);

  @override
  final String id;

  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<void> handoff(String destination) {
    throw UnsupportedError('No verified $id handoff is configured.');
  }

  @override
  Future<List<RideOption>> getFareQuotes(String destination) async {
    return const [];
  }
}
