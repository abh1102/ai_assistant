import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';

import '../models/coordinates.dart';

class LocationService {
  static const MethodChannel _channel = MethodChannel('aira/native');

  Future<TripCoordinates> resolveTrip(String destination) async {
    final pickup = await _currentLocation();
    final destinationPoint = await _geocodeDestination(destination);
    return TripCoordinates(pickup: pickup, destination: destinationPoint);
  }

  Future<Coordinates> _currentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError('Enable Android location services and try again.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied) {
      throw StateError('Location permission was denied.');
    }
    if (permission == LocationPermission.deniedForever) {
      throw StateError(
        'Location permission is blocked. Enable it in Android app settings.',
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return Coordinates(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }

  Future<Coordinates> _geocodeDestination(String address) async {
    final location = await _channel.invokeMapMethod<String, double>(
      'geocodeDestination',
      <String, String>{'address': address},
    );
    final latitude = location?['latitude'];
    final longitude = location?['longitude'];
    if (latitude == null || longitude == null) {
      throw StateError('Could not resolve “$address” to coordinates.');
    }
    return Coordinates(latitude: latitude, longitude: longitude);
  }
}
