import 'dart:ui' show Size;

import 'package:expenseflow/main.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' as mui;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:expenseflow/widgets/app_select.dart' as app_select;

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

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

    const navigationLabels = ['Home', 'Transactions', 'Reports', 'Profile'];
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

  testWidgets('navigation stays balanced and labels fit responsive widths', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const widths = [320.0, 360.0, 390.0, 412.0, 600.0];
    const labels = ['Home', 'Transactions', 'Reports', 'Profile'];

    for (final dark in [false, true]) {
      for (final width in widths) {
        tester.view.physicalSize = Size(width, 760);
        await tester.pumpWidget(
          mui.MaterialApp(
            theme: dark ? mui.ThemeData.dark() : mui.ThemeData.light(),
            home: const HomeScreen(),
          ),
        );
        await tester.pump();

        final centers = labels.map((label) {
          expect(find.text(label), findsOneWidget);
          return tester.getCenter(find.text(label)).dx;
        }).toList();
        expect(
          tester.getSize(find.text('Transactions')).height,
          lessThanOrEqualTo(
            width < 340
                ? 14
                : width < 380
                ? 16
                : 20,
          ),
        );
        final gaps = [
          for (var index = 1; index < centers.length; index++)
            centers[index] - centers[index - 1],
        ];
        expect(gaps, everyElement(closeTo(gaps.first, 1)));
        expect(tester.takeException(), isNull);
      }
    }
  });

  test(
    'category filter provides options with an empty transaction history',
    () {
      final options = transactionCategoryOptions([]);

      expect(options.first, 'All');
      expect(options, containsAll(['Food', 'Shopping', 'Health', 'Salary']));
      expect(options.where((category) => category == 'All'), hasLength(1));
    },
  );

  test(
    'category filter includes custom saved categories without duplicates',
    () {
      final options = transactionCategoryOptions([
        {'category': 'Pet Care'},
        {'category': 'Food'},
      ]);

      expect(options, contains('Pet Care'));
      expect(options.where((category) => category == 'Food'), hasLength(1));
    },
  );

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

  testWidgets('category options use an anchored popup on compact screens', (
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
    final category = find.text('Choose category');
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    expect(find.byType(mui.PopupMenuItem<String>), findsNWidgets(9));
    expect(find.text('Shopping'), findsWidgets);
    expect(find.text('Enter a title'), findsNothing);
    expect(find.text('Enter a valid amount'), findsNothing);
    await tester.tap(find.text('Shopping').last);
    await tester.pumpAndSettle();
    expect(find.text('Shopping'), findsOneWidget);

    await tester.ensureVisible(find.text('Cash'));
    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('COD'));
    await tester.pumpAndSettle();
    expect(find.text('COD'), findsOneWidget);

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

  testWidgets('selectors use the same anchored popup on wide screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var selected = 'Newest';
    await tester.pumpWidget(
      mui.MaterialApp(
        home: mui.Scaffold(
          body: mui.Center(
            child: mui.SizedBox(
              width: 260,
              child: mui.StatefulBuilder(
                builder: (context, setState) => app_select.AppSelect<String>(
                  value: selected,
                  items: const [
                    mui.DropdownMenuItem(
                      value: 'Newest',
                      child: mui.Text('Newest'),
                    ),
                    mui.DropdownMenuItem(
                      value: 'Oldest',
                      child: mui.Text('Oldest'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => selected = value);
                  },
                  decoration: const mui.InputDecoration(labelText: 'Sort'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Newest'));
    await tester.pumpAndSettle();
    expect(find.byType(mui.PopupMenuItem<String>), findsNWidgets(2));

    await tester.tap(find.text('Oldest').last);
    await tester.pumpAndSettle();
    expect(selected, 'Oldest');
    expect(find.text('Oldest'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dark transaction form uses readable matched dropdowns', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final theme = mui.ThemeData.dark();
    await tester.pumpWidget(
      mui.MaterialApp(
        theme: theme,
        home: const mui.Scaffold(body: EntrySheet()),
      ),
    );
    await tester.pumpAndSettle();

    final category = find.text('Choose category');
    expect(category, findsOneWidget);

    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pumpAndSettle();
    expect(find.text('Shopping'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Shopping').last);
    await tester.pumpAndSettle();

    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(EntrySheet)).height,
      lessThanOrEqualTo(360),
    );
    await tester.ensureVisible(find.byType(mui.TextFormField).first);
    await tester.tap(find.byType(mui.TextFormField).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save transaction'));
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
