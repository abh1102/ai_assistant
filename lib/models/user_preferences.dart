class UserPreferences {
  const UserPreferences({
    this.homeLocation = '',
    this.officeLocation = '',
    this.defaultPickup = '',
    this.vehicleType = 'bike',
    this.preferredProviders = const ['uber', 'rapido', 'ola'],
    this.maximumBudget = '',
    this.paymentMethodLabel = '',
    this.confirmationRequired = true,
  });

  final String homeLocation;
  final String officeLocation;
  final String defaultPickup;
  final String vehicleType;
  final List<String> preferredProviders;
  final String maximumBudget;
  final String paymentMethodLabel;
  final bool confirmationRequired;

  Map<String, Object?> toJson() => {
    'homeLocation': homeLocation,
    'officeLocation': officeLocation,
    'defaultPickup': defaultPickup,
    'vehicleType': vehicleType,
    'preferredProviders': preferredProviders,
    'maximumBudget': maximumBudget,
    'paymentMethodLabel': paymentMethodLabel,
    'confirmationRequired': confirmationRequired,
  };

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      homeLocation: json['homeLocation'] as String? ?? '',
      officeLocation: json['officeLocation'] as String? ?? '',
      defaultPickup: json['defaultPickup'] as String? ?? '',
      vehicleType: json['vehicleType'] as String? ?? 'bike',
      preferredProviders:
          (json['preferredProviders'] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          const ['uber', 'rapido', 'ola'],
      maximumBudget: json['maximumBudget'] as String? ?? '',
      paymentMethodLabel: json['paymentMethodLabel'] as String? ?? '',
      confirmationRequired: json['confirmationRequired'] as bool? ?? true,
    );
  }
}
