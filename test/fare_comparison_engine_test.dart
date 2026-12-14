import 'package:flutter_test/flutter_test.dart';

import 'package:abhi_ai/engine/fare_comparison_engine.dart';
import 'package:abhi_ai/models/ride_option.dart';

void main() {
  test('ranks comparable same-currency fares by price then pickup time', () {
    const options = [
      RideOption(
        provider: 'unavailable',
        vehicleCategory: 'bike',
        available: false,
        fareSource: FareSource.live,
        fare: 40,
      ),
      RideOption(
        provider: 'estimate',
        vehicleCategory: 'bike',
        available: true,
        fareSource: FareSource.estimate,
        fare: 10,
      ),
      RideOption(
        provider: 'slower',
        vehicleCategory: 'bike',
        available: true,
        fareSource: FareSource.live,
        fare: 30,
        currency: 'INR',
        estimatedPickupMinutes: 9,
      ),
      RideOption(
        provider: 'faster',
        vehicleCategory: 'bike',
        available: true,
        fareSource: FareSource.manual,
        fare: 30,
        currency: 'INR',
        estimatedPickupMinutes: 4,
      ),
      RideOption(
        provider: 'different category',
        vehicleCategory: 'cab',
        available: true,
        fareSource: FareSource.live,
        fare: 5,
        currency: 'INR',
        estimatedPickupMinutes: 1,
      ),
      RideOption(
        provider: 'stale',
        vehicleCategory: 'bike',
        available: true,
        fareSource: FareSource.stale,
        fare: 1,
        currency: 'INR',
      ),
    ];

    final ranked = FareComparisonEngine().rankReliableFares(
      options,
      vehicleCategory: 'bike',
      currency: 'INR',
    );

    expect(ranked.map((option) => option.provider), ['faster', 'slower']);
  });
}
