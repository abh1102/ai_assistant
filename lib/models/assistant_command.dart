enum AssistantIntent {
  bookRide,
  compareFares,
  openProvider,
  cancelTask,
  unsupported,
}

enum VehicleType { bike, cab, auto }

class AssistantCommand {
  const AssistantCommand({
    required this.intent,
    this.vehicleType,
    this.destination,
    this.provider,
  });

  final AssistantIntent intent;
  final VehicleType? vehicleType;
  final String? destination;
  final String? provider;

  AssistantCommand copyWith({String? destination, VehicleType? vehicleType}) {
    return AssistantCommand(
      intent: intent,
      vehicleType: vehicleType ?? this.vehicleType,
      destination: destination ?? this.destination,
      provider: provider,
    );
  }
}
