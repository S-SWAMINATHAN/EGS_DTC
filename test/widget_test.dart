import 'dart:ui' show Size;

import 'package:expenseflow/main.dart';
import 'package:material_ui/material_ui.dart' as mui;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ExpenseFlow placeholder test', () {
    expect(1 + 1, 2);
  });

  testWidgets('signup validates email and password confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const mui.MaterialApp(home: AuthScreen()));
    await tester.tap(find.text('New here? Create an account'));
    await tester.pumpAndSettle();

    final fields = find.byType(mui.TextFormField);
    await tester.enterText(fields.at(0), 'Taylor Doe');
    await tester.enterText(fields.at(1), 'invalid-email');
    await tester.enterText(fields.at(2), 'secure123');
    await tester.enterText(fields.at(3), 'different123');
    await tester.tap(find.widgetWithText(mui.FilledButton, 'Create account'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
  });
}
