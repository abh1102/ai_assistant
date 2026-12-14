import '../models/assistant_command.dart';

class CommandParser {
  AssistantCommand parse(String input) {
    final normalized = input.trim();
    final lower = normalized.toLowerCase();

    if (RegExp(r'\b(cancel|stop|abort)\b').hasMatch(lower)) {
      return const AssistantCommand(intent: AssistantIntent.cancelTask);
    }

    final openMatch = RegExp(
      r'\bopen\s+(uber|rapido|ola)\b',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (openMatch != null) {
      return AssistantCommand(
        intent: AssistantIntent.openProvider,
        provider: openMatch.group(1)!.toLowerCase(),
      );
    }

    if (RegExp(
          r'\b(compare|cheapest|lowest|fares?|prices?)\b',
        ).hasMatch(lower) &&
        !RegExp(r'\b(book|request)\b').hasMatch(lower)) {
      return AssistantCommand(
        intent: AssistantIntent.compareFares,
        vehicleType: _vehicleType(lower),
        destination: _destination(normalized),
      );
    }

    if (RegExp(
      r'\b(book|request|ride|cab|taxi|bike|auto|scooter|go|travel)\b|take me|drop me',
    ).hasMatch(lower)) {
      return AssistantCommand(
        intent: AssistantIntent.bookRide,
        vehicleType: _vehicleType(lower),
        destination: _destination(normalized),
      );
    }

    return const AssistantCommand(intent: AssistantIntent.unsupported);
  }

  VehicleType? _vehicleType(String input) {
    if (RegExp(r'\b(bike|bicycle|scooter|two[- ]?wheeler)\b').hasMatch(input)) {
      return VehicleType.bike;
    }
    if (RegExp(r'\b(auto|tuk[- ]?tuk)\b').hasMatch(input)) {
      return VehicleType.auto;
    }
    if (RegExp(r'\b(cab|car|taxi)\b').hasMatch(input)) {
      return VehicleType.cab;
    }
    return null;
  }

  String? _destination(String input) {
    final matches = RegExp(
      r'\bto\s+(.+)$',
      caseSensitive: false,
    ).allMatches(input.trim());
    if (matches.isEmpty) return null;

    var value = matches.last.group(1)?.trim();
    value = value?.replaceFirst(
      RegExp(
        r'\s+(?:please|for me|thanks|using|with|on)\b.*$',
        caseSensitive: false,
      ),
      '',
    );
    value = value?.replaceAll(RegExp(r'[.!?,]+$'), '').trim();
    return value == null || value.isEmpty ? null : value;
  }
}
