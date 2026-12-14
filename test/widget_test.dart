import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:abhi_ai/main.dart';

void main() {
  testWidgets('AIRA text chat sends a message', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AiraApp());
    await tester.pumpAndSettle();

    expect(find.text('AIRA'), findsOneWidget);
    expect(find.text('Ask AIRA...'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Book a bike');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();

    expect(find.text('Book a bike'), findsOneWidget);
    expect(find.textContaining('Where would you like to go?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Book a ride');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.textContaining('bike, auto, or cab'), findsOneWidget);

    await tester.tap(find.widgetWithText(ActionChip, 'Auto'));
    await tester.pumpAndSettle();
    expect(find.textContaining('type or say any destination'), findsOneWidget);
  });
}
