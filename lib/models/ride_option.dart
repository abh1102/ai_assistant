enum FareSource { live, estimate, manual, unavailable, stale }

class RideOption {
  const RideOption({
    required this.provider,
    required this.vehicleCategory,
    required this.available,
    required this.fareSource,
    this.fare,
    this.currency,
    this.estimatedPickupMinutes,
    this.lastUpdatedAt,
  });

  final String provider;
  final String vehicleCategory;
  final bool available;
  final FareSource fareSource;
  final double? fare;
  final String? currency;
  final int? estimatedPickupMinutes;
  final DateTime? lastUpdatedAt;

  bool get hasComparableFare =>
      available &&
      fare != null &&
      currency != null &&
      (fareSource == FareSource.live || fareSource == FareSource.manual);
}
