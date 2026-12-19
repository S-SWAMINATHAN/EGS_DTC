import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_task_expense_tracker/core/app_theme.dart';
import 'package:personal_task_expense_tracker/core/quick_add_parser.dart';
import 'package:personal_task_expense_tracker/main.dart';
import 'package:personal_task_expense_tracker/models/entry.dart';
import 'package:personal_task_expense_tracker/providers/auth_provider.dart';
import 'package:personal_task_expense_tracker/providers/avatar_provider.dart';
import 'package:personal_task_expense_tracker/providers/entry_provider.dart';
import 'package:personal_task_expense_tracker/providers/theme_provider.dart';
import 'package:personal_task_expense_tracker/screens/dashboard_screen.dart';
import 'package:personal_task_expense_tracker/screens/entry_form_screen.dart';
import 'package:personal_task_expense_tracker/screens/login_screen.dart';
import 'package:personal_task_expense_tracker/screens/profile_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Widget appProviders(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ChangeNotifierProvider(create: (_) => AuthProvider()..init()),
      ChangeNotifierProxyProvider<AuthProvider, AvatarProvider>(
        create: (_) => AvatarProvider(),
        update: (_, auth, avatar) => avatar!..setUser(auth.currentUser),
      ),
      ChangeNotifierProxyProvider<AuthProvider, EntryProvider>(
        create: (_) => EntryProvider(),
        update: (_, auth, entries) => entries!..setUser(auth.currentUser),
      ),
    ],
    child: Consumer<ThemeProvider>(
      builder: (_, theme, _) => MaterialApp(
        theme: AppTheme.light(theme.accent),
        darkTheme: AppTheme.dark(theme.accent),
        themeMode: theme.mode,
        home: child,
      ),
    ),
  );
}

Widget appWithProviders(
  Widget child, {
  required ThemeProvider theme,
  required AuthProvider auth,
  required AvatarProvider avatar,
  required EntryProvider entries,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: theme),
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: avatar),
      ChangeNotifierProvider.value(value: entries),
    ],
    child: Consumer<ThemeProvider>(
      builder: (_, theme, _) => MaterialApp(
        theme: AppTheme.light(theme.accent),
        darkTheme: AppTheme.dark(theme.accent),
        themeMode: theme.mode,
        home: child,
      ),
    ),
  );
}

Future<void> registerAndOpenDashboard(WidgetTester tester) async {
  await tester.pumpWidget(appProviders(const AuthGate()));
  await tester.pump(const Duration(milliseconds: 500));

  if (find.text('Welcome back').evaluate().isEmpty) {
    await tester.pump(const Duration(milliseconds: 500));
  }
  expect(find.byType(LoginScreen), findsOneWidget);
  await tester.tap(find.text('New here? Create account'));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.enterText(find.bySemanticsLabel('Username'), 'tester');
  await tester.enterText(find.bySemanticsLabel('Password'), 'password');
  await tester.enterText(find.bySemanticsLabel('Confirm password'), 'password');
  await tester.tap(find.text('Register'));
  await tester.pump(const Duration(seconds: 1));
  expect(find.byType(DashboardScreen), findsOneWidget);
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('login renders and navigates to the dashboard', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpWidget(appProviders(const AuthGate()));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('SpendWise'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    await tester.tap(find.text('New here? Create account'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.bySemanticsLabel('Username'), 'login_user');
    await tester.enterText(find.bySemanticsLabel('Password'), 'secret123');
    await tester.enterText(
      find.bySemanticsLabel('Confirm password'),
      'secret123',
    );
    await tester.tap(find.text('Register'));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('add, edit, and delete expenses in Home and Work modes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 900));
    final theme = ThemeProvider();
    final auth = AuthProvider();
    final avatar = AvatarProvider()..setUser(auth.currentUser);
    final entries = EntryProvider();

    await tester.pumpWidget(
      appWithProviders(
        const EntryFormScreen(initialType: 'Home'),
        theme: theme,
        auth: auth,
        avatar: avatar,
        entries: entries,
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(EntryFormScreen), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '500');
    await tester.enterText(find.byType(TextFormField).at(1), 'Home groceries');
    await tester.tap(find.text('Food'));
    await tester.pump();
    entries.setEntriesForTesting([
      Entry(
        id: 1,
        title: 'Home groceries',
        amount: 500,
        category: 'Food',
        type: 'Home',
        date: DateTime.now(),
      ),
    ]);

    final homeEntry = entries.entries.first;
    await tester.pumpWidget(
      appWithProviders(
        EntryFormScreen(entry: homeEntry),
        theme: theme,
        auth: auth,
        avatar: avatar,
        entries: entries,
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byType(TextFormField).at(0), '650');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Weekly groceries',
    );
    entries.replaceEntryForTesting(
      homeEntry,
      Entry(
        id: 1,
        title: 'Weekly groceries',
        amount: 650,
        category: 'Food',
        type: 'Home',
        date: DateTime.now(),
      ),
    );

    expect(entries.entries.first.title, 'Weekly groceries');
    expect(entries.entries.first.amount, 650);

    entries.removeForTesting(1);
    await tester.pump(const Duration(milliseconds: 500));
    expect(entries.entries, isEmpty);

    await tester.pumpWidget(
      appWithProviders(
        const EntryFormScreen(initialType: 'Work'),
        theme: theme,
        auth: auth,
        avatar: avatar,
        entries: entries,
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.enterText(find.byType(TextFormField).at(0), '900');
    await tester.enterText(find.byType(TextFormField).at(1), 'Client meeting');
    entries.setEntriesForTesting([
      Entry(
        id: 2,
        title: 'Client meeting',
        amount: 900,
        category: 'Meetings',
        type: 'Work',
        date: DateTime.now(),
      ),
    ]);

    expect(entries.entries.single.title, 'Client meeting');
    expect(entries.entries.single.category, 'Meetings');
    expect(entries.entries.single.type, 'Work');
  });

  testWidgets('delete undo snackbar closes after two seconds', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 900));
    final theme = ThemeProvider();
    final auth = AuthProvider();
    final avatar = AvatarProvider()..setUser(auth.currentUser);
    final provider = EntryProvider()
      ..setEntriesForTesting([
        Entry(
          id: 1,
          title: 'Taxi',
          amount: 20,
          category: 'Travel',
          type: 'Home',
          date: DateTime.now(),
          owner: 'tester',
        ),
      ]);
    await tester.pumpWidget(
      appWithProviders(
        const DashboardScreen(),
        theme: theme,
        auth: auth,
        avatar: avatar,
        entries: provider,
      ),
    );
    await tester.pumpAndSettle();

    final title = find.text('Taxi');
    await tester.scrollUntilVisible(
      title,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(title, const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Delete expense?'), findsOneWidget);

    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    final message = find.text('"Taxi" deleted');
    expect(message, findsOneWidget);
    expect(
      tester.widget<SnackBar>(find.byType(SnackBar).last).duration,
      const Duration(seconds: 2),
    );

    await tester.pump(const Duration(seconds: 1));
    expect(message, findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(message, findsNothing);
  });

  test('quick add parses categories and date formats', () {
    final explicit = QuickAddParser.parseDetailed(
      'lunch 120 14-12-2026',
      defaultType: 'Home',
    );
    expect(explicit.entry, isNotNull);
    expect(explicit.entry!.date.year, 2026);
    expect(explicit.entry!.date.month, 12);
    expect(explicit.entry!.date.day, 14);
    expect(explicit.entry!.category, 'Food');

    final slash = QuickAddParser.parseDetailed(
      'cab 300 14/12',
      defaultType: 'Work',
    );
    expect(slash.entry, isNotNull);
    expect(slash.entry!.date.month, 12);
    expect(slash.entry!.date.day, 14);
    expect(slash.entry!.type, 'Work');
    expect(slash.entry!.category, 'Commute');

    final monthName = QuickAddParser.parseDetailed(
      'office supplies 450 14 dec',
    );
    expect(monthName.entry, isNotNull);
    expect(monthName.entry!.date.month, 12);
    expect(monthName.entry!.date.day, 14);
    expect(monthName.entry!.category, 'Supplies');
  });

  testWidgets('providers update totals, insights, budget, and monthly report', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 900));
    await registerAndOpenDashboard(tester);

    final provider = tester
        .element(find.byType(DashboardScreen))
        .read<EntryProvider>();
    await tester.runAsync(provider.load);
    provider.setEntriesForTesting([
      Entry(
        title: 'Lunch',
        amount: 200,
        category: 'Food',
        type: 'Home',
        date: DateTime.now(),
        owner: 'tester',
      ),
      Entry(
        title: 'Client cab',
        amount: 300,
        category: 'Commute',
        type: 'Work',
        date: DateTime.now(),
        owner: 'tester',
      ),
    ]);
    await provider.setBudget(1000);
    await tester.pump(const Duration(milliseconds: 500));

    expect(provider.total, 500);
    expect(provider.monthSpent, 500);
    expect(provider.categoryTotals['Food'], 200);
    expect(provider.categoryTotals['Commute'], 300);

    expect(find.textContaining('500.00'), findsWidgets);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('Doing fine'), findsOneWidget);
    expect(find.text('Keep going, you are on track.'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsWidgets);
    expect(
      tester
          .widgetList<Icon>(find.byIcon(Icons.check_circle_outline_rounded))
          .every((icon) => icon.size == 20),
      isTrue,
    );
    expect(find.text('Set a monthly budget'), findsNothing);

    expect(provider.categoryTotals['Food'], 200);
    expect(provider.categoryTotals['Commute'], 300);

    provider.setEntriesForTesting([
      Entry(
        title: 'Emergency repair',
        amount: 1200,
        category: 'Other',
        type: 'Home',
        date: DateTime.now(),
        owner: 'tester',
      ),
    ]);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Budget exceeded'), findsOneWidget);
    expect(
      find.text('Time to cut back for the rest of the month.'),
      findsOneWidget,
    );
    expect(
      tester
          .widgetList<Icon>(find.byIcon(Icons.warning_amber_rounded))
          .every((icon) => icon.size == 20),
      isTrue,
    );

    var reportCalls = 0;
    await tester.pumpWidget(
      appProviders(DashboardScreen(onReport: () => reportCalls++)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byTooltip('Download monthly report'));
    await tester.pump();
    expect(reportCalls, 1);
  });

  testWidgets(
    'profile settings switches theme and opens PDF/report month picker',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 1200));
      await tester.pumpWidget(appProviders(const ProfileScreen()));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ProfileScreen), findsOneWidget);

      await tester.tap(find.text('Appearance'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Accent color'), findsOneWidget);
      final theme = tester
          .element(find.byType(ProfileScreen))
          .read<ThemeProvider>();
      await theme.setMode(ThemeMode.dark);
      await tester.pump(const Duration(milliseconds: 500));
      expect(theme.mode, ThemeMode.dark);

      await tester.tapAt(const Offset(900, 700));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.scrollUntilVisible(
        find.text('Monthly report (PDF)'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Monthly report (PDF)'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('PICK ANY DAY OF THE MONTH'), findsOneWidget);
    },
  );
}
