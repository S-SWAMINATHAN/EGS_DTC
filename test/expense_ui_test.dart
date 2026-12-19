import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_task_expense_tracker/core/app_categories.dart';
import 'package:personal_task_expense_tracker/core/app_colors.dart';
import 'package:personal_task_expense_tracker/core/app_theme.dart';
import 'package:personal_task_expense_tracker/core/app_text_styles.dart';
import 'package:personal_task_expense_tracker/providers/auth_provider.dart';
import 'package:personal_task_expense_tracker/providers/avatar_provider.dart';
import 'package:personal_task_expense_tracker/providers/entry_provider.dart';
import 'package:personal_task_expense_tracker/providers/theme_provider.dart';
import 'package:personal_task_expense_tracker/screens/dashboard_screen.dart';
import 'package:personal_task_expense_tracker/screens/entry_form_screen.dart';
import 'package:personal_task_expense_tracker/screens/profile_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _providers(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ChangeNotifierProvider(create: (_) => AuthProvider()),
      ChangeNotifierProvider(create: (_) => AvatarProvider()),
      ChangeNotifierProvider(create: (_) => EntryProvider()),
    ],
    child: Consumer<ThemeProvider>(
      builder: (_, theme, _) => MaterialApp(
        theme: AppTheme.light(theme.accent),
        darkTheme: AppTheme.dark(theme.accent),
        home: child,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home and Work show six categories in a three-column grid', (
    tester,
  ) async {
    await tester.pumpWidget(_providers(const EntryFormScreen()));
    await tester.pump();

    final homeGrid = tester.widget<GridView>(find.byType(GridView).first);
    final homeDelegate =
        homeGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(homeDelegate.crossAxisCount, 3);
    expect(AppCategories.homeList.length, 6);
    for (final category in AppCategories.homeList) {
      expect(find.text(category), findsOneWidget);
    }

    await tester.tap(find.text('Work').first);
    await tester.pump();

    final workGrid = tester.widget<GridView>(find.byType(GridView).first);
    final workDelegate =
        workGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(workDelegate.crossAxisCount, 3);
    expect(AppCategories.workList.length, 6);
    for (final category in AppCategories.workList) {
      expect(find.text(category), findsOneWidget);
    }
  });

  testWidgets('Dashboard report button invokes onReport', (tester) async {
    var reportCalls = 0;
    await tester.pumpWidget(
      _providers(DashboardScreen(onReport: () => reportCalls++)),
    );
    await tester.pump();

    expect(
      tester
          .widget<Icon>(find.byIcon(Icons.account_balance_wallet_outlined))
          .size,
      20,
    );
    expect(find.text('Budget Tip'), findsOneWidget);
    expect(
      find.text('Set a monthly budget to track your spending limits.'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.waving_hand_rounded), findsNothing);
    final budgetIcon = find.byIcon(Icons.account_balance_wallet_outlined);
    final budgetStatusRow = find.ancestor(
      of: budgetIcon,
      matching: find.byType(Row),
    );
    expect(
      tester.widget<Row>(budgetStatusRow.first).crossAxisAlignment,
      CrossAxisAlignment.start,
    );
    final iconPadding = find.ancestor(
      of: budgetIcon,
      matching: find.byType(Padding),
    );
    expect(
      tester.widget<Padding>(iconPadding.first).padding,
      const EdgeInsets.only(top: 2),
    );
    final button = find.byTooltip('Download monthly report');
    expect(button, findsOneWidget);
    final iconButton = find.ancestor(
      of: button,
      matching: find.byType(IconButton),
    );
    expect(tester.widget<IconButton>(iconButton).style, isNull);
    await tester.tap(button);
    await tester.pump();
    expect(reportCalls, 1);
  });

  testWidgets('Rupee symbol is aligned with the amount field', (tester) async {
    await tester.pumpWidget(_providers(const EntryFormScreen()));
    await tester.pump();

    final rupee = find.byKey(const Key('rupee-symbol'));
    expect(rupee, findsOneWidget);
    final rupeeRect = tester.getRect(rupee);
    final amountRect = tester.getRect(find.byType(TextFormField).first);

    expect(rupeeRect.center.dx, lessThan(amountRect.center.dx));
    expect((rupeeRect.center.dy - amountRect.center.dy).abs(), lessThan(20));
  });

  testWidgets('Dark mode secondary labels use readable light slate', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Builder(
          builder: (context) =>
              Text('Total', style: AppTextStyles.captionOf(context)),
        ),
      ),
    );

    expect(
      tester.widget<Text>(find.text('Total')).style!.color,
      AppColors.textSecondaryDark,
    );
    final darkScheme = AppTheme.dark().colorScheme;
    final chartColors = AppColors.chartColors(darkScheme);
    expect(chartColors, hasLength(6));
    expect(chartColors.toSet(), hasLength(6));
    expect(
      chartColors.every(
        (color) =>
            color.computeLuminance() >
            darkScheme.surface.computeLuminance() + 0.15,
      ),
      isTrue,
    );
    expect(darkScheme.primary, const Color(0xFF22C55E));
    expect(darkScheme.onSurface, const Color(0xFFF9FAFB));
    expect(darkScheme.onSurfaceVariant, const Color(0xFFD1D5DB));
    expect(AppTheme.dark().scaffoldBackgroundColor, const Color(0xFF121714));
    expect(darkScheme.surface, const Color(0xFF1C2420));
    expect(AppTheme.light().scaffoldBackgroundColor, const Color(0xFFF4F7F5));
    expect(AppTheme.light().colorScheme.primary, const Color(0xFF14532D));
    expect(AppTheme.light().colorScheme.secondary, const Color(0xFF10B981));
    expect(AppTheme.light().colorScheme.surface, const Color(0xFFFFFFFF));
    expect(
      AppTheme.light().colorScheme.outlineVariant,
      const Color(0xFFE2E8F0),
    );
    expect(AppTheme.dark().colorScheme.secondary, const Color(0xFF86EFAC));
    expect(
      AppTheme.dark().floatingActionButtonTheme.backgroundColor,
      const Color(0xFF22C55E),
    );
    expect(
      AppTheme.light().floatingActionButtonTheme.backgroundColor,
      const Color(0xFF14532D),
    );
    expect(AppColors.textSecondary, const Color(0xFF475569));
    expect(AppColors.statusGreen, const Color(0xFF065F46));
    expect(AppColors.statusBackground, const Color(0xFFECFDF5));
    expect(AppColors.statusBorder, const Color(0xFFA7F3D0));
    expect(AppColors.warningAmber, const Color(0xFFD97706));
  });

  testWidgets('Streak achievements are on Profile, not Dashboard', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 900));
    await tester.pumpWidget(_providers(const DashboardScreen()));
    await tester.pump(const Duration(milliseconds: 800));

    final dashboardScroll = tester.widget<CustomScrollView>(
      find.byType(CustomScrollView),
    );
    final bottomPadding = dashboardScroll.slivers.last as SliverPadding;
    expect(bottomPadding.padding, const EdgeInsets.only(bottom: 100));

    expect(find.text('No streak yet'), findsNothing);
    for (final badge in [
      'First entry',
      '10 entries',
      '3-day streak',
      '7-day streak',
      'Budget hero',
    ]) {
      expect(find.text(badge), findsNothing);
    }

    final allCenter = tester.getCenter(find.text('All'));
    final homeCenter = tester.getCenter(find.text('Home'));
    final workCenter = tester.getCenter(find.text('Work'));
    final firstGap = homeCenter.dx - allCenter.dx;
    final secondGap = workCenter.dx - homeCenter.dx;
    expect((firstGap - secondGap).abs(), lessThan(1));

    await tester.binding.setSurfaceSize(const Size(320, 900));
    await tester.pumpWidget(_providers(const ProfileScreen()));
    await tester.pump();

    expect(find.text('No streak yet'), findsOneWidget);
    final badgeGrid = tester.widget<GridView>(find.byType(GridView));
    final badgeDelegate =
        badgeGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(badgeDelegate.crossAxisCount, 2);
    expect(
      (badgeGrid.childrenDelegate as SliverChildListDelegate).children.length,
      5,
    );
    for (final badge in [
      'First entry',
      '10 entries',
      '3-day streak',
      '7-day streak',
      'Budget hero',
    ]) {
      expect(find.text(badge), findsOneWidget);
      final paragraph = tester.renderObject<RenderParagraph>(find.text(badge));
      expect(paragraph.didExceedMaxLines, isFalse, reason: badge);
    }
  });
}
