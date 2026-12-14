import 'package:flutter_test/flutter_test.dart';

import 'package:abhi_ai/models/assistant_command.dart';
import 'package:abhi_ai/services/command_parser.dart';

void main() {
  final parser = CommandParser();

  test('parses ride type and destination', () {
    final command = parser.parse('Book a bike to Cyber City.');

    expect(command.intent, AssistantIntent.bookRide);
    expect(command.vehicleType, VehicleType.bike);
    expect(command.destination, 'Cyber City');
  });

  test('accepts different multi-word destinations from natural phrasing', () {
    final airport = parser.parse(
      'Could you get me a cab to Indira Gandhi International Airport, please?',
    );
    final office = parser.parse('Take me to my office');
    final neighborhood = parser.parse('I need a ride to New Town Kolkata');

    expect(airport.intent, AssistantIntent.bookRide);
    expect(airport.vehicleType, VehicleType.cab);
    expect(airport.destination, 'Indira Gandhi International Airport');
    expect(office.intent, AssistantIntent.bookRide);
    expect(office.destination, 'my office');
    expect(neighborhood.destination, 'New Town Kolkata');
  });

  test('recognizes saved location aliases and provider launch command', () {
    final office = parser.parse('Book a cab to my office');
    final open = parser.parse('Open Uber');

    expect(office.destination, 'my office');
    expect(office.vehicleType, VehicleType.cab);
    expect(open.intent, AssistantIntent.openProvider);
    expect(open.provider, 'uber');
  });

  test('does not turn unsupported text into a ride request', () {
    expect(parser.parse('Tell me a joke').intent, AssistantIntent.unsupported);
    expect(
      parser.parse('Cancel my current task').intent,
      AssistantIntent.cancelTask,
    );
  });
}
