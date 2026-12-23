import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snapcal/features/auth/auth_screen.dart';

void main() {
  testWidgets('SnapCal auth screen renders', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: AuthScreen()));

    expect(find.text('SnapCal'), findsOneWidget);
    expect(find.text('AI Diet Chat & Calorie Tracker'), findsOneWidget);
    expect(find.text('Mulai (Fase 1)'), findsOneWidget);
  });
}
