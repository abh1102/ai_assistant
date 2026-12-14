import 'assistant_command.dart';

enum AutomationTaskState {
  awaitingConfirmation,
  handingOff,
  bookingUnknown,
  failed,
  cancelled,
}

class AutomationTask {
  const AutomationTask({
    required this.destination,
    required this.vehicleType,
    this.state = AutomationTaskState.awaitingConfirmation,
  });

  final String destination;
  final VehicleType? vehicleType;
  final AutomationTaskState state;

  AutomationTask copyWith({AutomationTaskState? state}) {
    return AutomationTask(
      destination: destination,
      vehicleType: vehicleType,
      state: state ?? this.state,
    );
  }
}
