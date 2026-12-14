import '../models/ride_option.dart';

class FareComparisonEngine {
  List<RideOption> rankReliableFares(
    Iterable<RideOption> options, {
    required String vehicleCategory,
    required String currency,
  }) {
    final reliable = options
        .where(
          (option) =>
              option.hasComparableFare &&
              option.vehicleCategory == vehicleCategory &&
              option.currency!.toUpperCase() == currency.toUpperCase(),
        )
        .toList();
    reliable.sort((a, b) {
      final fareOrder = a.fare!.compareTo(b.fare!);
      if (fareOrder != 0) return fareOrder;
      return (a.estimatedPickupMinutes ?? 1 << 30).compareTo(
        b.estimatedPickupMinutes ?? 1 << 30,
      );
    });
    return reliable;
  }

  List<RideOption> rankPickupTimes(
    Iterable<RideOption> options, {
    required String vehicleCategory,
  }) {
    final available = options
        .where(
          (option) =>
              option.available &&
              option.vehicleCategory == vehicleCategory &&
              option.estimatedPickupMinutes != null,
        )
        .toList();
    available.sort(
      (a, b) => a.estimatedPickupMinutes!.compareTo(b.estimatedPickupMinutes!),
    );
    return available;
  }
}
