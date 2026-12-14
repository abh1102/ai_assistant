import 'package:flutter/services.dart';

class NativeRideService {
  static const MethodChannel _channel = MethodChannel('aira/native');

  Future<bool> isUberAvailable() async {
    return await _channel.invokeMethod<bool>('isUberAvailable') ?? false;
  }

  Future<bool> isProviderAvailable(String provider) async {
    if (provider == 'uber') return isUberAvailable();
    return await _channel.invokeMethod<bool>(
          'isProviderAppAvailable',
          <String, String>{'provider': provider},
        ) ??
        false;
  }

  Future<void> openUber() async {
    await _channel.invokeMethod<void>('openUber');
  }

  Future<void> openProviderApp(String provider) async {
    if (provider == 'uber') {
      await openUber();
      return;
    }
    await _channel.invokeMethod<void>('openProviderApp', <String, String>{
      'provider': provider,
    });
  }

  Future<void> launchUberRide(String destination) async {
    if (destination.trim().isEmpty) {
      throw ArgumentError.value(
        destination,
        'destination',
        'Must not be empty',
      );
    }
    await _channel.invokeMethod<void>('launchUberRide', <String, String>{
      'destination': destination.trim(),
    });
  }

  Future<void> launchProviderRide(String provider, String destination) async {
    if (provider == 'uber') {
      await launchUberRide(destination);
    } else {
      await openProviderApp(provider);
    }
  }
}
