import 'dart:ui' show Size;

import 'package:expenseflow/main.dart';
import 'package:intl/intl.dart';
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

  testWidgets('compact app bar exposes refresh and logout without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const mui.MaterialApp(home: HomeScreen()));
    await tester.pump();

    const navigationLabels = [
      'Home',
      'Transactions',
      'Reports',
      'Rewards',
      'Profile',
    ];
    final labelCenters = navigationLabels.map((label) {
      expect(find.text(label), findsOneWidget);
      return tester.getCenter(find.text(label)).dx;
    }).toList();
    final itemGaps = [
      for (var index = 1; index < labelCenters.length; index++)
        labelCenters[index] - labelCenters[index - 1],
    ];
    expect(itemGaps, everyElement(closeTo(itemGaps.first, 1)));

    expect(find.byTooltip('More options'), findsOneWidget);
    expect(find.byTooltip('Refresh'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('More options'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Refresh'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
  });

  testWidgets('budget validation clears and preserves grouped decimals', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Map<String, dynamic>? result;
    await tester.pumpWidget(
      mui.MaterialApp(
        home: mui.Builder(
          builder: (context) => mui.Scaffold(
            body: mui.TextButton(
              onPressed: () async {
                result = await mui.showDialog<Map<String, dynamic>>(
                  context: context,
                  builder: (_) => const BudgetDialog(),
                );
              },
              child: const mui.Text('Open budget'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open budget'));
    await tester.pumpAndSettle();
    final amountField = find.byType(mui.TextFormField).last;
    await tester.enterText(amountField, '0');
    await tester.tap(find.widgetWithText(mui.FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid amount'), findsOneWidget);

    await tester.enterText(amountField, '1,234.50');
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid amount'), findsNothing);
    await tester.tap(find.widgetWithText(mui.FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(result?['amount'], 1234.5);
  });

  testWidgets('category menu stays the width of the transaction field', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const mui.MaterialApp(home: mui.Scaffold(body: EntrySheet())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Enter a title'), findsNothing);
    expect(find.text('Enter a valid amount'), findsNothing);
    final category = find.byType(mui.DropdownButton<String>).first;
    final dropdown = tester.widget<mui.DropdownButton<String>>(category);
    final field = find.ancestor(
      of: category,
      matching: find.byType(mui.InputDecorator),
    );

    expect(dropdown.menuWidth, closeTo(tester.getSize(field.first).width, 1));
    expect(dropdown.items, hasLength(9));
    await tester.tap(category);
    await tester.pumpAndSettle();
    expect(find.text('Enter a title'), findsNothing);
    expect(find.text('Enter a valid amount'), findsNothing);
    await tester.tap(find.text('Shopping').last);
    await tester.pumpAndSettle();

    final titleField = find.byType(mui.TextFormField).first;
    final amountField = find.byType(mui.TextFormField).last;
    await tester.ensureVisible(find.text('Save transaction'));
    await tester.tap(find.widgetWithText(mui.FilledButton, 'Save transaction'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a title'), findsOneWidget);
    expect(find.text('Enter a valid amount'), findsOneWidget);
    await tester.enterText(titleField, 'Groceries');
    await tester.enterText(amountField, '1,234.50');
    await tester.pumpAndSettle();
    expect(find.text('Enter a title'), findsNothing);
    expect(find.text('Enter a valid amount'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('date picker preserves the selected calendar day', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = DateTime.now();
    final selectedDate = DateTime(now.year, now.month, now.day);
    final dateString =
        '${DateFormat('yyyy-MM-dd').format(selectedDate)}T00:00:00+14:00';
    String dateLabel(DateTime value) => DateFormat('dd MMM yyyy').format(value);

    await tester.pumpWidget(
      mui.MaterialApp(
        home: mui.Scaffold(
          body: EntrySheet(
            entry: {
              'title': 'Test transaction',
              'amount': 10,
              'type': 'Expense',
              'category': 'Food',
              'payment_method': 'Cash',
              'date': dateString,
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final selectedLabel = dateLabel(selectedDate);
    expect(find.text(selectedLabel), findsOneWidget);

    await tester.ensureVisible(find.text(selectedLabel));
    await tester.tap(find.text(selectedLabel));
    await tester.pumpAndSettle();
    expect(
      find.text(DateFormat('EEE, MMM d').format(selectedDate)),
      findsOneWidget,
    );

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text(selectedLabel), findsOneWidget);

    await tester.ensureVisible(find.text(selectedLabel));
    await tester.tap(find.text(selectedLabel));
    await tester.pumpAndSettle();
    final nextDate = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day == 1 ? 2 : selectedDate.day - 1,
    );
    await tester.tap(find.text('${nextDate.day}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text(dateLabel(nextDate)), findsOneWidget);

    await tester.ensureVisible(find.text(dateLabel(nextDate)));
    await tester.tap(find.text(dateLabel(nextDate)));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    final nextMonth = DateTime(nextDate.year, nextDate.month + 1, 1);
    await tester.tap(find.text('1').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text(dateLabel(nextMonth)), findsOneWidget);
  });
}
