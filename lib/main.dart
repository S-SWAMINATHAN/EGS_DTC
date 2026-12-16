import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:intl/intl.dart';
import 'package:printing/printing.dart';

import 'coin_store.dart';
import 'db_helper.dart';
import 'db_init.dart';
import 'profile_page.dart';
import 'reward_popup.dart';
import 'report_export.dart';
import 'rewards_page.dart';
import 'sound_service.dart';
import 'transaction_animations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDatabase();
  runApp(const ExpenseFlowApp());
}

const purple = Color(0xFF16A085);
const deepPurple = Color(0xFF102C35);
const pageBg = Color(0xFFF5F1E8);
const green = Color(0xFF16A085);
const red = Color(0xFFC2182B);
const orange = Color(0xFFE9B96E);
const goldText = Color(0xFF9A6A20);
const chartColors = [
  green,
  Color(0xFFE9B96E),
  red,
  Color(0xFF3996D8),
  Color(0xFF75B09C),
  Color(0xFFB56B5B),
];
NumberFormat cash = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);
final appThemeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

String currencySymbol(String currency) => switch (currency) {
  'USD' => r'$',
  'EUR' => '€',
  'GBP' => '£',
  _ => '₹',
};

void setCurrencyFormat(String currency) {
  cash = NumberFormat.currency(
    locale: currency == 'INR' ? 'en_IN' : 'en_US',
    symbol: currencySymbol(currency),
    decimalDigits: 0,
  );
}

String monthKey(DateTime d) => DateFormat('yyyy-MM').format(d);

DateTime _calendarDate(DateTime date) =>
    DateTime(date.year, date.month, date.day);

DateTime? _parseCalendarDate(Object? value) {
  final raw = value?.toString() ?? '';
  final datePart = raw.length >= 10
      ? DateTime.tryParse(raw.substring(0, 10))
      : null;
  final parsed = datePart ?? DateTime.tryParse(raw);
  return parsed == null ? null : _calendarDate(parsed);
}

double? _parseAmount(String value) {
  final normalized = value.trim().replaceAll(',', '');
  if (normalized.isEmpty) return null;
  final amount = double.tryParse(normalized);
  return amount == null || !amount.isFinite ? null : amount;
}

String _formatExactCurrency(double amount) {
  final decimalDigits = amount == amount.truncateToDouble() ? 0 : 2;
  return NumberFormat.currency(
    locale: cash.locale,
    symbol: cash.currencySymbol,
    decimalDigits: decimalDigits,
  ).format(amount);
}

InputDecoration _dropdownDecoration({
  String? labelText,
  String? hintText,
  IconData? icon,
}) => InputDecoration(
  labelText: labelText,
  hintText: hintText,
  prefixIcon: icon == null ? null : Icon(icon, color: green, size: 19),
  filled: true,
  fillColor: Colors.white,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide.none,
  ),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide.none,
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide.none,
  ),
);

InputDecoration _authInputDecoration(String label, IconData icon) =>
    InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: green, size: 19),
      filled: true,
      fillColor: pageBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: red),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: red),
      ),
    );

class ExpenseFlowApp extends StatelessWidget {
  const ExpenseFlowApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: appThemeMode,
    builder: (context, mode, _) => MaterialApp(
      title: 'ExpenseFlow',
      debugShowCheckedModeBanner: false,
      themeMode: mode,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: pageBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          brightness: Brightness.light,
          primary: green,
          secondary: orange,
          surface: pageBg,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: pageBg,
          foregroundColor: deepPurple,
          elevation: 0,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: green.withValues(alpha: .14),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              color: states.contains(WidgetState.selected) ? green : deepPurple,
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
            ),
          ),
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {TargetPlatform.android: ZoomPageTransitionsBuilder()},
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF142125),
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          brightness: Brightness.dark,
          primary: const Color(0xFF49C7A7),
          secondary: orange,
          surface: const Color(0xFF1E3035),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF142125),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const AuthGate(),
    ),
  );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    await DBHelper.database;
    if (DBHelper.currentUserId != null) {
      final profile = await DBHelper.getProfile();
      setCurrencyFormat('${profile['currency'] ?? 'INR'}');
      appThemeMode.value = profile['theme'] == 'Dark'
          ? ThemeMode.dark
          : ThemeMode.light;
    }
    if (!mounted) return;
    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        backgroundColor: deepPurple,
        body: Center(child: CircularProgressIndicator(color: green)),
      );
    }
    return DBHelper.currentUser == null
        ? const AuthScreen()
        : const HomeScreen();
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final formKey = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  bool isLogin = true;
  bool busy = false;
  bool obscure = true;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy || !formKey.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      if (isLogin) {
        await DBHelper.login(email: email.text.trim(), password: password.text);
      } else {
        await DBHelper.signUp(
          name: name.text.trim(),
          email: email.text.trim(),
          password: password.text,
        );
      }
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: red,
        ),
      );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.account_balance_wallet_rounded,
                    color: green,
                    size: 42,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'ExpenseFlow',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: deepPurple,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    isLogin
                        ? 'Welcome back. Your finances, at a glance.'
                        : 'Create an account to organize your finances.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF65777A)),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: deepPurple.withValues(alpha: .08),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: AutofillGroup(
                      child: Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              isLogin ? 'Sign in' : 'Create your account',
                              style: const TextStyle(
                                color: deepPurple,
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              isLogin
                                  ? 'Enter your details to continue.'
                                  : 'Use a valid email and a secure password.',
                              style: const TextStyle(
                                color: Color(0xFF65777A),
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 20),
                            if (!isLogin) ...[
                              TextFormField(
                                controller: name,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.name],
                                decoration: _authInputDecoration(
                                  'Full name',
                                  Icons.person,
                                ),
                                validator: (value) {
                                  final v = value?.trim() ?? '';
                                  if (v.isEmpty) return 'Enter your name';
                                  if (v.length < 2) {
                                    return 'Enter at least 2 characters';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                            ],
                            TextFormField(
                              controller: email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              decoration: _authInputDecoration(
                                'Email address',
                                Icons.email,
                              ),
                              validator: (value) {
                                final v = value?.trim() ?? '';
                                if (v.isEmpty) return 'Enter your email';
                                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(v)) {
                                  return 'Enter a valid email address';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: password,
                              obscureText: obscure,
                              textInputAction: isLogin
                                  ? TextInputAction.done
                                  : TextInputAction.next,
                              autofillHints: [
                                isLogin
                                    ? AutofillHints.password
                                    : AutofillHints.newPassword,
                              ],
                              onFieldSubmitted: isLogin
                                  ? (_) => submit()
                                  : null,
                              decoration:
                                  _authInputDecoration(
                                    'Password',
                                    Icons.lock,
                                  ).copyWith(
                                    suffixIcon: IconButton(
                                      tooltip: obscure
                                          ? 'Show password'
                                          : 'Hide password',
                                      onPressed: () =>
                                          setState(() => obscure = !obscure),
                                      color: deepPurple,
                                      icon: Icon(
                                        obscure
                                            ? Icons.visibility
                                            : Icons.visibility_off,
                                      ),
                                    ),
                                  ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Enter your password';
                                }
                                if (!isLogin && value.length < 6) {
                                  return 'Use at least 6 characters';
                                }
                                return null;
                              },
                            ),
                            if (!isLogin) ...[
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: confirmPassword,
                                obscureText: obscure,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => submit(),
                                decoration:
                                    _authInputDecoration(
                                      'Confirm password',
                                      Icons.lock,
                                    ).copyWith(
                                      suffixIcon: IconButton(
                                        tooltip: obscure
                                            ? 'Show password'
                                            : 'Hide password',
                                        onPressed: () =>
                                            setState(() => obscure = !obscure),
                                        color: deepPurple,
                                        icon: Icon(
                                          obscure
                                              ? Icons.visibility
                                              : Icons.visibility_off,
                                        ),
                                      ),
                                    ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Confirm your password';
                                  }
                                  if (value != password.text) {
                                    return 'Passwords do not match';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Password must be at least 6 characters.',
                                style: TextStyle(
                                  color: Color(0xFF65777A),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 50,
                              child: FilledButton(
                                onPressed: busy ? null : submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: green,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: busy
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        isLogin ? 'Sign in' : 'Create account',
                                      ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => setState(() {
                                      isLogin = !isLogin;
                                      password.clear();
                                      confirmPassword.clear();
                                      obscure = true;
                                      formKey.currentState?.reset();
                                    }),
                              child: Text(
                                isLogin
                                    ? 'New here? Create an account'
                                    : 'Already have an account? Sign in',
                                style: const TextStyle(
                                  color: deepPurple,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  List<Map<String, dynamic>> entries = [], budgets = [], goals = [];
  List<Map<String, dynamic>> reportBudgets = [];
  bool loading = true, failed = false;
  bool exporting = false;
  int tab = 0;
  int? selectedCat;
  String filter = 'All',
      query = '',
      categoryFilter = 'All',
      sortMode = 'Newest';
  String reportPeriod = 'Monthly';
  DateTime reportMonth = DateTime.now();
  DateTime reportAnchor = DateTime.now();
  DateTime? customReportStart, customReportEnd;
  late final AnimationController intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void initState() {
    super.initState();
    final userId = DBHelper.currentUserId;
    if (userId != null) CoinStore.instance.setUser(userId);
    DBHelper.getProfile()
        .then((profile) {
          setCurrencyFormat('${profile['currency'] ?? 'INR'}');
          appThemeMode.value = profile['theme'] == 'Dark'
              ? ThemeMode.dark
              : ThemeMode.light;
          if (mounted) setState(() {});
        })
        .catchError((Object error) {
          if (mounted) toast('Could not load preferences: $error', error: true);
        });
    SoundService.instance.load();
    refreshAll();
  }

  @override
  void dispose() {
    intro.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('Your saved data will remain on this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await DBHelper.logout();
    await CoinStore.instance.setUser(null);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthGate()),
      (_) => false,
    );
  }

  Future<void> refreshAll() async {
    if (failed && mounted) {
      setState(() {
        loading = true;
        failed = false;
      });
    }
    CoinStore.instance.load();
    try {
      final r = await Future.wait([
        DBHelper.getTasks(),
        DBHelper.getBudgets(monthKey(DateTime.now())),
        DBHelper.getGoals(),
        DBHelper.getBudgets(monthKey(reportMonth)),
      ]);
      if (!mounted) return;
      setState(() {
        entries = r[0];
        budgets = r[1];
        goals = r[2];
        reportBudgets = r[3];
        loading = false;
        failed = false;
      });
      intro.forward(from: 0);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        failed = entries.isEmpty;
      });
      toast('Could not load saved data: $e', error: true);
    }
  }

  /// Runs a database write. The UI is only refreshed/confirmed on success.
  Future<bool> _run(
    Future<void> Function() job, {
    String failure = 'Failed',
  }) async {
    try {
      await job();
      return true;
    } catch (e) {
      if (mounted) toast('$failure: $e', error: true);
      return false;
    }
  }

  bool _isThisMonth(Map<String, dynamic> e) =>
      monthKey(_parseCalendarDate(e['date']) ?? DateTime.now()) ==
      monthKey(DateTime.now());

  double _sum(Iterable<Map<String, dynamic>> list) =>
      list.fold(0.0, (s, e) => s + (e['amount'] as num).toDouble());

  double get income => _sum(entries.where((e) => e['type'] == 'Income'));
  double get expense => _sum(entries.where((e) => e['type'] != 'Income'));
  double get balance => income - expense;
  double get monthIncome =>
      _sum(entries.where((e) => e['type'] == 'Income' && _isThisMonth(e)));
  double get monthExpense =>
      _sum(entries.where((e) => e['type'] != 'Income' && _isThisMonth(e)));
  double get totalSaved =>
      goals.fold(0.0, (s, g) => s + (g['saved'] as num).toDouble());
  double get totalTarget =>
      goals.fold(0.0, (s, g) => s + (g['target'] as num).toDouble());

  double _spentFor(Object? category) => _sum(
    entries.where(
      (e) =>
          e['type'] != 'Income' && e['category'] == category && _isThisMonth(e),
    ),
  );

  List<Map<String, dynamic>> get visibleEntries =>
      entries.where((e) {
        final type = (e['type'] ?? 'Expense').toString();
        final matches = filter == 'All' || filter == type;
        final matchesCategory =
            categoryFilter == 'All' || '${e['category']}' == categoryFilter;
        final text =
            '${e['title']} ${e['category']} ${e['payment_method'] ?? ''}'
                .toLowerCase();
        return matches && matchesCategory && text.contains(query.toLowerCase());
      }).toList()..sort((a, b) {
        switch (sortMode) {
          case 'Highest':
            return (b['amount'] as num).compareTo(a['amount'] as num);
          case 'Lowest':
            return (a['amount'] as num).compareTo(b['amount'] as num);
          case 'Oldest':
            return '${a['date']}'.compareTo('${b['date']}');
          default:
            return '${b['date']}'.compareTo('${a['date']}');
        }
      });

  void toast(String text, {bool error = false}) {
    HapticFeedback.lightImpact();
    final m = ScaffoldMessenger.of(context);
    m.hideCurrentSnackBar();
    m.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? red : deepPurple,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }

  Future<void> openEntry([Map<String, dynamic>? entry]) async {
    SoundService.instance.play(SoundKind.click);
    final saved = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      backgroundColor: Colors.transparent,
      builder: (_) => EntrySheet(entry: entry),
    );
    // The sheet only returns data after the database write succeeded.
    if (saved == null || !mounted) return;
    final isIncome = saved['type'] == 'Income';
    final amount = (saved['amount'] as num).toDouble();
    await refreshAll();
    if (!mounted) return;
    if (entry != null) {
      // Editing never awards coins.
      await showTransactionFeedback(
        context,
        kind: AnimKind.success,
        amount: amount,
      );
      return;
    }
    int? earned;
    int? newBalance;
    try {
      final award = await CoinStore.instance.awardForTransaction(
        saved['id'] as int,
      );
      newBalance = award.balance;
      if (award.earned) earned = CoinStore.coinsPerTransaction;
    } catch (e) {
      if (mounted) {
        toast(
          'Transaction saved, but coins could not be added: $e',
          error: true,
        );
      }
    }
    if (!mounted) return;
    await showTransactionFeedback(
      context,
      kind: isIncome ? AnimKind.income : AnimKind.expense,
      amount: amount,
      coinsEarned: earned,
      balance: newBalance,
    );
    if (mounted) _checkBudgetAlert(saved);
  }

  /// Plays an alert when a NEW expense pushes its category over the budget.
  void _checkBudgetAlert(Map<String, dynamic> saved) {
    if (saved['type'] == 'Income') return;
    final cat = saved['category'];
    final matches = budgets.where((b) => b['category'] == cat);
    if (matches.isEmpty) return;
    final limit = (matches.first['amount'] as num).toDouble();
    final amt = (saved['amount'] as num).toDouble();
    final d = _parseCalendarDate(saved['date']) ?? DateTime.now();
    if (monthKey(d) != monthKey(DateTime.now())) return;
    final spent = _spentFor(cat);
    if (limit > 0 && spent > limit && spent - amt <= limit) {
      SoundService.instance.play(SoundKind.alert);
      toast(
        'Budget exceeded for $cat by ${_formatExactCurrency(spent - limit)}',
        error: true,
      );
    }
  }

  Future<void> deleteEntry(Map<String, dynamic> e) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete transaction?'),
        content: const Text('This record will be removed from your history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: red),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    final ok = await _run(() async {
      await DBHelper.deleteTask(e['id'] as int);
    }, failure: 'Delete failed');
    if (!ok) return;
    await refreshAll();
    SoundService.instance.play(SoundKind.delete);
    if (mounted) toast('Transaction deleted');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        children: [
          const Icon(
            Icons.account_balance_wallet_rounded,
            color: green,
            size: 25,
          ),
          const SizedBox(width: 10),
          const Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ExpenseFlow',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: deepPurple,
                  ),
                ),
                Text(
                  'Your money, in control',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: deepPurple),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        ListenableBuilder(
          listenable: CoinStore.instance,
          builder: (_, _) => CoinChip(coins: CoinStore.instance.balance),
        ),
        ListenableBuilder(
          listenable: SoundService.instance,
          builder: (_, _) => IconButton(
            tooltip: SoundService.instance.enabled ? 'Sound on' : 'Sound off',
            onPressed: () {
              final on = !SoundService.instance.enabled;
              SoundService.instance.setEnabled(on);
              toast(on ? 'Sound effects on' : 'Sound effects off');
            },
            icon: Icon(
              SoundService.instance.enabled
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              color: SoundService.instance.enabled ? orange : deepPurple,
            ),
          ),
        ),
        if (MediaQuery.sizeOf(context).width >= 400)
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              SoundService.instance.play(SoundKind.click);
              refreshAll();
            },
            icon: const Icon(Icons.refresh_rounded, color: deepPurple),
          ),
        if (MediaQuery.sizeOf(context).width < 400)
          PopupMenuButton<String>(
            tooltip: 'More options',
            onSelected: (value) {
              if (value == 'refresh') {
                SoundService.instance.play(SoundKind.click);
                refreshAll();
              } else {
                _logout();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'refresh',
                child: Row(
                  children: [
                    Icon(Icons.refresh_rounded),
                    SizedBox(width: 8),
                    Text('Refresh'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded),
                    SizedBox(width: 8),
                    Text('Logout'),
                  ],
                ),
              ),
            ],
          )
        else
          IconButton(
            tooltip: 'Logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded, color: deepPurple),
          ),
        const SizedBox(width: 2),
      ],
    ),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: loading
            ? const Center(child: CircularProgressIndicator(color: purple))
            : failed
            ? _errorView()
            : RefreshIndicator(
                onRefresh: refreshAll,
                child: IndexedStack(
                  index: tab,
                  children: [
                    _dashboard(),
                    _transactionsPage(),
                    _reportsPage(),
                    const RewardsPage(),
                    ProfilePage(
                      onPreferencesChanged: (currency, theme) {
                        setState(() {
                          setCurrencyFormat(currency);
                          appThemeMode.value = theme == 'Dark'
                              ? ThemeMode.dark
                              : ThemeMode.light;
                        });
                      },
                      onLogout: _logout,
                    ),
                    _budgetPage(),
                    _goalsPage(),
                  ],
                ),
              ),
      ),
    ),
    floatingActionButton: (tab == 0 || tab == 1) && !loading && !failed
        ? FloatingActionButton.extended(
            onPressed: () => openEntry(),
            backgroundColor: green,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add),
            label: const Text('Add transaction'),
          )
        : null,
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab > 4 ? 0 : tab,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (v) {
        SoundService.instance.play(SoundKind.click);
        setState(() => tab = v);
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard),
          selectedIcon: Icon(Icons.dashboard),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long),
          label: 'Transactions',
        ),
        NavigationDestination(
          icon: Icon(Icons.analytics),
          selectedIcon: Icon(Icons.analytics),
          label: 'Reports',
        ),
        NavigationDestination(
          icon: Icon(Icons.card_giftcard_outlined),
          selectedIcon: Icon(Icons.card_giftcard),
          label: 'Rewards',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    ),
  );

  Widget _errorView() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const EmptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Could not load your data',
            subtitle: 'Your saved transactions are safe. Please try again.',
          ),
          FilledButton.icon(
            onPressed: refreshAll,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
            style: FilledButton.styleFrom(backgroundColor: purple),
          ),
        ],
      ),
    ),
  );

  /// Subtle one-time fade + slide-up used for dashboard cards.
  Widget _reveal(int i, Widget child) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: 380 + i * 90),
    curve: Curves.easeOutCubic,
    builder: (_, v, c) => Opacity(
      opacity: v,
      child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: c),
    ),
    child: child,
  );

  Widget _dashboard() => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
    children: [
      const Text(
        'Your Dashboard',
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.bold,
          color: deepPurple,
        ),
      ),
      Text(
        DateFormat('EEEE, dd MMM yyyy').format(DateTime.now()),
        style: const TextStyle(color: Colors.grey, fontSize: 12),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => setState(() => tab = 1),
              icon: const Icon(Icons.receipt_long, size: 17),
              label: const Text(
                'Transactions',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => setState(() => tab = 3),
              icon: const Icon(Icons.card_giftcard, size: 17),
              label: const Text(
                'Rewards',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: 'Budgets and savings',
            icon: const Icon(Icons.more_horiz),
            onSelected: (value) =>
                setState(() => tab = value == 'budget' ? 5 : 6),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'budget', child: Text('Monthly budgets')),
              PopupMenuItem(value: 'savings', child: Text('Savings goals')),
            ],
          ),
        ],
      ),
      const SizedBox(height: 17),
      _reveal(0, _balanceCard()),
      const SizedBox(height: 13),
      _reveal(
        1,
        Row(
          children: [
            Expanded(
              child: _summary('Income', income, green, Icons.south_west),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: _summary('Expenses', expense, red, Icons.north_east),
            ),
          ],
        ),
      ),
      const SizedBox(height: 13),
      _reveal(2, _monthlyComparisonCard()),
      const SizedBox(height: 13),
      _reveal(3, _monthlyTrendsCard()),
      const SizedBox(height: 13),
      _reveal(4, _coinCard()),
      const SizedBox(height: 13),
      _reveal(5, _savingsCard()),
      const SizedBox(height: 22),
      _section('Spending by category', 'This month'),
      const SizedBox(height: 11),
      _chartCard(),
      const SizedBox(height: 22),
      _section('Budget progress', 'This month'),
      const SizedBox(height: 11),
      _budgetOverview(),
      const SizedBox(height: 22),
      _section('Recent transactions', 'Latest activity'),
      const SizedBox(height: 11),
      TextField(
        onChanged: (v) => setState(() => query = v),
        decoration: InputDecoration(
          hintText: 'Search title, category or payment',
          prefixIcon: const Icon(Icons.search, color: purple),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      const SizedBox(height: 9),
      Row(
        children: [
          Expanded(child: _transactionTypeCard('All', deepPurple)),
          const SizedBox(width: 8),
          Expanded(child: _transactionTypeCard('Income', green)),
          const SizedBox(width: 8),
          Expanded(child: _transactionTypeCard('Expense', red)),
        ],
      ),
      const SizedBox(height: 13),
      Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 56,
              child: DropdownButtonFormField<String>(
                initialValue: categoryFilter,
                isExpanded: true,
                menuMaxHeight: math.min(
                  280,
                  MediaQuery.sizeOf(context).height * .4,
                ),
                borderRadius: BorderRadius.circular(14),
                dropdownColor: Colors.white,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: green,
                ),
                style: const TextStyle(
                  color: deepPurple,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                decoration: _dropdownDecoration(labelText: 'Category').copyWith(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                items:
                    [
                          'All',
                          ...entries
                              .map((e) => '${e['category']}')
                              .toSet()
                              .toList()
                            ..sort(),
                        ]
                        .map(
                          (v) => DropdownMenuItem(
                            value: v,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Text(v, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                        )
                        .toList(),
                onChanged: (v) => setState(() => categoryFilter = v ?? 'All'),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 56,
              child: DropdownButtonFormField<String>(
                initialValue: sortMode,
                isExpanded: true,
                menuMaxHeight: math.min(
                  280,
                  MediaQuery.sizeOf(context).height * .4,
                ),
                borderRadius: BorderRadius.circular(14),
                dropdownColor: Colors.white,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: green,
                ),
                style: const TextStyle(
                  color: deepPurple,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                decoration: _dropdownDecoration(labelText: 'Sort').copyWith(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                items: const ['Newest', 'Oldest', 'Highest', 'Lowest']
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(v, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => sortMode = v ?? 'Newest'),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      if (visibleEntries.isEmpty)
        const EmptyState(
          icon: Icons.receipt_long,
          title: 'No transactions found',
          subtitle: 'Add a transaction to see it here.',
        )
      else
        ...visibleEntries.take(5).map(_entryTile),
    ],
  );

  Widget _transactionTypeCard(String value, Color accent) {
    final selected = filter == value;
    return Semantics(
      button: true,
      selected: selected,
      label: '$value transactions',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          SoundService.instance.play(SoundKind.click);
          setState(() => filter = value);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 46),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? accent : Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? Colors.white : accent,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _balanceCard() => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF102C35), Color(0xFF16A085)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: purple.withValues(alpha: .2),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.account_balance_wallet, color: Colors.white70, size: 18),
            SizedBox(width: 8),
            Text(
              'TOTAL BALANCE',
              style: TextStyle(
                color: Colors.white70,
                letterSpacing: 1.2,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        RollingMoney(
          value: balance,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 31,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 17),
        Container(height: 1, color: Colors.white24),
        const SizedBox(height: 14),
        _balanceLine('Income', income, Colors.greenAccent),
        const SizedBox(height: 9),
        _balanceLine('Expenses', expense, const Color(0xFFFFA5B0)),
      ],
    ),
  );

  Widget _balanceLine(String label, double amount, Color c) => Row(
    children: [
      Icon(Icons.circle, color: c, size: 9),
      const SizedBox(width: 8),
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      const Spacer(),
      RollingMoney(
        value: amount,
        alignment: Alignment.centerRight,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
    ],
  );

  Widget _summary(String label, double amount, Color color, IconData icon) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: color),
                const Spacer(),
                Text(
                  label,
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 10),
            RollingMoney(
              value: amount,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ],
        ),
      );

  Widget _monthlyComparisonCard() {
    final total = monthIncome + monthExpense;
    final expenseShare = total == 0 ? 0.0 : monthExpense / total;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'This month',
                  style: TextStyle(
                    color: deepPurple,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(
                DateFormat('MMMM yyyy').format(DateTime.now()),
                style: const TextStyle(color: Colors.grey, fontSize: 10),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _monthlyValue('Income', monthIncome, green)),
              const SizedBox(width: 14),
              Expanded(child: _monthlyValue('Expenses', monthExpense, red)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 9,
              child: Row(
                children: [
                  Expanded(
                    flex: total == 0 ? 1 : (1000 * (1 - expenseShare)).round(),
                    child: Container(color: green),
                  ),
                  Expanded(
                    flex: total == 0 ? 1 : (1000 * expenseShare).round(),
                    child: Container(color: red),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Net savings ${cash.format(monthIncome - monthExpense)}',
            style: TextStyle(
              color: monthIncome >= monthExpense ? green : red,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _monthlyValue(String label, double amount, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
      const SizedBox(height: 3),
      Text(
        cash.format(amount),
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
    ],
  );

  Widget _monthlyTrendsCard() {
    final now = DateTime.now();
    final lastMonths = List.generate(
      6,
      (index) => DateTime(now.year, now.month - 5 + index),
    );
    final totals = <String, (double, double)>{};
    for (final entry in entries) {
      final date = _parseCalendarDate(entry['date']);
      if (date == null) continue;
      final key = monthKey(date);
      final current = totals[key] ?? (0, 0);
      final amount = (entry['amount'] as num).toDouble();
      totals[key] = entry['type'] == 'Income'
          ? (current.$1 + amount, current.$2)
          : (current.$1, current.$2 + amount);
    }
    final maxValue = totals.values.fold<double>(
      0,
      (max, value) => math.max(max, math.max(value.$1, value.$2)),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          for (final month in lastMonths)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 43,
                    child: Text(
                      DateFormat('MMM').format(month),
                      style: const TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        _trendBar(
                          totals[monthKey(month)]?.$1 ?? 0,
                          maxValue,
                          green,
                        ),
                        const SizedBox(height: 3),
                        _trendBar(
                          totals[monthKey(month)]?.$2 ?? 0,
                          maxValue,
                          red,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const Row(
            children: [
              Icon(Icons.circle, size: 8, color: green),
              SizedBox(width: 4),
              Text('Income', style: TextStyle(fontSize: 10)),
              SizedBox(width: 12),
              Icon(Icons.circle, size: 8, color: red),
              SizedBox(width: 4),
              Text('Expenses', style: TextStyle(fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _trendBar(double value, double maxValue, Color color) =>
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: maxValue <= 0 ? 0 : value / maxValue),
        duration: const Duration(milliseconds: 450),
        builder: (_, ratio, _) => Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: ratio.clamp(0, 1),
            child: Container(
              height: 5,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ),
      );

  Widget _transactionsPage() => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
    children: [
      const Text(
        'Transactions',
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.bold,
          color: deepPurple,
        ),
      ),
      Text(
        '${visibleEntries.length} saved transaction${visibleEntries.length == 1 ? '' : 's'}',
        style: const TextStyle(color: Colors.grey, fontSize: 12),
      ),
      const SizedBox(height: 14),
      TextField(
        onChanged: (value) => setState(() => query = value),
        decoration: InputDecoration(
          hintText: 'Search title, category or payment',
          prefixIcon: const Icon(Icons.search, color: green),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      const SizedBox(height: 9),
      Row(
        children: [
          for (final item in [
            ('All', deepPurple),
            ('Income', green),
            ('Expense', red),
          ]) ...[
            if (item.$1 != 'All') const SizedBox(width: 8),
            Expanded(child: _transactionTypeCard(item.$1, item.$2)),
          ],
        ],
      ),
      const SizedBox(height: 13),
      Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 56,
              child: DropdownButtonFormField<String>(
                initialValue: categoryFilter,
                isExpanded: true,
                menuMaxHeight: math.min(
                  280,
                  MediaQuery.sizeOf(context).height * .4,
                ),
                borderRadius: BorderRadius.circular(14),
                decoration: _dropdownDecoration(labelText: 'Category').copyWith(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                items:
                    [
                          'All',
                          ...entries
                              .map((entry) => '${entry['category']}')
                              .toSet()
                              .toList()
                            ..sort(),
                        ]
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Text(
                                value,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                onChanged: (value) =>
                    setState(() => categoryFilter = value ?? 'All'),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 56,
              child: DropdownButtonFormField<String>(
                initialValue: sortMode,
                isExpanded: true,
                menuMaxHeight: math.min(
                  280,
                  MediaQuery.sizeOf(context).height * .4,
                ),
                borderRadius: BorderRadius.circular(14),
                decoration: _dropdownDecoration(labelText: 'Sort').copyWith(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
                items: const ['Newest', 'Oldest', 'Highest', 'Lowest']
                    .map(
                      (value) => DropdownMenuItem(
                        value: value,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(value),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => sortMode = value ?? 'Newest'),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (visibleEntries.isEmpty)
        const EmptyState(
          icon: Icons.receipt_long,
          title: 'No transactions found',
          subtitle: 'Try changing your filters or add a transaction.',
        )
      else
        ...visibleEntries.map(_entryTile),
    ],
  );

  Widget _coinCard() => ListenableBuilder(
    listenable: CoinStore.instance,
    builder: (_, _) => Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF3CF), Color(0xFFFFE19A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const CoinIcon(size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Reward coins',
                  style: TextStyle(fontSize: 11, color: Color(0xFF6B4300)),
                ),
                RollingCount(
                  value: CoinStore.instance.balance,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: goldText,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: Text(
              'Earn ${CoinStore.coinsPerTransaction} coins for every new transaction',
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 10, color: Color(0xFF6B4300)),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _savingsCard() {
    final net = monthIncome - monthExpense;
    final rate = monthIncome > 0 ? net / monthIncome * 100 : null;
    final goalP = totalTarget <= 0
        ? 0.0
        : (totalSaved / totalTarget).clamp(0.0, 1.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.savings, color: purple, size: 18),
              SizedBox(width: 8),
              Text(
                'Savings insight',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: deepPurple,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Saved this month',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                    RollingMoney(
                      value: net,
                      style: TextStyle(
                        color: net >= 0 ? green : red,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Savings rate',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                    Text(
                      rate == null ? '--' : '${rate.round()}%',
                      style: TextStyle(
                        color: rate == null || rate >= 0 ? deepPurple : red,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (goals.isEmpty)
            const Text(
              'Create a savings goal in the Savings tab to track progress here.',
              style: TextStyle(color: Colors.grey, fontSize: 11),
            )
          else ...[
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: goalP),
              duration: const Duration(milliseconds: 800),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: v,
                  minHeight: 9,
                  color: green,
                  backgroundColor: pageBg,
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              '${cash.format(totalSaved)} of ${cash.format(totalTarget)} saved across ${goals.length} goal${goals.length == 1 ? '' : 's'}',
              style: const TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }

  Widget _section(String title, String subtitle) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: deepPurple,
          ),
        ),
      ),
      Text(subtitle, style: const TextStyle(fontSize: 11, color: purple)),
    ],
  );

  void _tapDonut(
    Offset p,
    double size,
    List<MapEntry<String, double>> data,
    double total,
  ) {
    final d = p - Offset(size / 2, size / 2);
    if (d.distance < 55) {
      setState(() => selectedCat = null);
      return;
    }
    if (d.distance > size / 2) return;
    var a = math.atan2(d.dy, d.dx) + math.pi / 2;
    if (a < 0) a += 2 * math.pi;
    var acc = 0.0;
    for (var i = 0; i < data.length; i++) {
      acc += data[i].value / total * 2 * math.pi;
      if (a <= acc) {
        setState(() => selectedCat = selectedCat == i ? null : i);
        return;
      }
    }
  }

  Widget _chartCard() {
    final Map<String, double> map = {};
    for (final e in entries.where(
      (x) => x['type'] != 'Income' && _isThisMonth(x),
    )) {
      final k = '${e['category']}';
      map[k] = (map[k] ?? 0) + (e['amount'] as num).toDouble();
    }
    final data = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = data.fold(0.0, (s, e) => s + e.value);
    final sel = (selectedCat != null && selectedCat! < data.length)
        ? selectedCat
        : null;
    const donutSize = 170.0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: data.isEmpty
          ? const EmptyState(
              icon: Icons.donut_large,
              title: 'No expense data yet',
              subtitle: 'Your chart appears after adding expenses.',
            )
          : Column(
              children: [
                SizedBox(
                  width: donutSize,
                  height: donutSize,
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey('${total}_${data.length}'),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 900),
                    curve: Curves.easeOutCubic,
                    builder: (_, t, _) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (d) =>
                          _tapDonut(d.localPosition, donutSize, data, total),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(donutSize, donutSize),
                            painter: DonutPainter(
                              values: data.map((e) => e.value).toList(),
                              colors: chartColors,
                              progress: t,
                              selected: sel,
                            ),
                          ),
                          SizedBox(
                            width: 100,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    sel == null ? 'SPEND' : data[sel].key,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    cash.format(
                                      (sel == null ? total : data[sel].value) *
                                          t,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: deepPurple,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < data.length; i++)
                  _categoryRow(i, data[i], total, i == sel),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Total expenses  ${cash.format(total)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: deepPurple,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _categoryRow(
    int i,
    MapEntry<String, double> e,
    double total,
    bool selected,
  ) {
    final c = chartColors[i % chartColors.length];
    final share = total <= 0 ? 0.0 : e.value / total;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => selectedCat = selected ? null : i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? c.withValues(alpha: .09) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    e.key,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
                Text(
                  cash.format(e.value),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 34,
                  child: Text(
                    '${(share * 100).toStringAsFixed(0)}%',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: share),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: v,
                  minHeight: 4,
                  color: c,
                  backgroundColor: pageBg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _budgetOverview() {
    if (budgets.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            const Icon(Icons.pie_chart_outline, color: purple),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'No budgets yet. Set limits to track your spending.',
                style: TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ),
            TextButton(
              onPressed: () => setState(() => tab = 5),
              child: const Text('Set budget'),
            ),
          ],
        ),
      );
    }
    double ratio(Map<String, dynamic> b) {
      final limit = (b['amount'] as num).toDouble();
      return limit <= 0 ? 0 : _spentFor(b['category']) / limit;
    }

    final top = [...budgets]..sort((a, b) => ratio(b).compareTo(ratio(a)));
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 15, 15, 3),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          ...top.take(3).map(_budgetBar),
          if (budgets.length > 3)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => tab = 5),
                child: Text('View all ${budgets.length} budgets'),
              ),
            )
          else
            const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _budgetBar(Map<String, dynamic> b) {
    final spent = _spentFor(b['category']);
    final limit = (b['amount'] as num).toDouble();
    final ratio = limit <= 0 ? 0.0 : spent / limit;
    final c = ratio >= 1 ? red : (ratio >= .8 ? orange : purple);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            children: [
              Icon(categoryIcon('${b['category']}'), size: 16, color: c),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '${b['category']}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: TextStyle(
                  color: c,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio.clamp(0.0, 1.0).toDouble()),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 8,
                color: c,
                backgroundColor: pageBg,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              '${_formatExactCurrency(spent)} of ${_formatExactCurrency(limit)}',
              style: const TextStyle(color: Colors.grey, fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _entryTile(Map<String, dynamic> e) {
    final inc = e['type'] == 'Income';
    final color = inc ? green : red;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(categoryIcon('${e['category']}'), color: color, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${e['title']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                Text(
                  '${e['category']} • ${dateLabel(e['date'])} • ${e['payment_method'] ?? 'Cash'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.grey, fontSize: 9),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${inc ? '+' : '-'}${cash.format((e['amount'] as num).toDouble())}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => openEntry(e),
                    icon: const Icon(Icons.edit, color: purple, size: 17),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => deleteEntry(e),
                    icon: const Icon(Icons.delete, color: red, size: 17),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  ({DateTime start, DateTime end}) _reportRange() {
    final anchor = DateTime(
      reportAnchor.year,
      reportAnchor.month,
      reportAnchor.day,
    );
    switch (reportPeriod) {
      case 'Daily':
        return (start: anchor, end: anchor.add(const Duration(days: 1)));
      case 'Weekly':
        final monday = anchor.subtract(Duration(days: anchor.weekday - 1));
        return (start: monday, end: monday.add(const Duration(days: 7)));
      case 'Yearly':
        final start = DateTime(anchor.year);
        return (start: start, end: DateTime(anchor.year + 1));
      case 'Custom':
        final start =
            customReportStart ?? DateTime(reportMonth.year, reportMonth.month);
        final lastDay =
            customReportEnd ??
            DateTime(reportMonth.year, reportMonth.month + 1, 0);
        return (
          start: DateTime(start.year, start.month, start.day),
          end: DateTime(lastDay.year, lastDay.month, lastDay.day + 1),
        );
      default:
        final start = DateTime(reportMonth.year, reportMonth.month);
        return (
          start: start,
          end: DateTime(reportMonth.year, reportMonth.month + 1),
        );
    }
  }

  List<Map<String, dynamic>> _entriesInRange(DateTime start, DateTime end) =>
      entries.where((entry) {
        final date = _parseCalendarDate(entry['date']);
        return date != null && !date.isBefore(start) && date.isBefore(end);
      }).toList();

  Future<void> _pickReportDate() async {
    if (reportPeriod == 'Custom') {
      final range = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2000),
        lastDate: DateTime.now().add(const Duration(days: 366)),
        initialDateRange: DateTimeRange(
          start:
              customReportStart ??
              DateTime(reportMonth.year, reportMonth.month),
          end:
              customReportEnd ??
              DateTime(reportMonth.year, reportMonth.month + 1, 0),
        ),
      );
      if (range == null) return;
      setState(() {
        customReportStart = range.start;
        customReportEnd = range.end;
        reportAnchor = range.start;
        reportMonth = DateTime(range.start.year, range.start.month);
      });
      await refreshAll();
      return;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: reportAnchor,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 366)),
    );
    if (picked == null) return;
    setState(() {
      reportAnchor = picked;
      reportMonth = DateTime(picked.year, picked.month);
    });
    await refreshAll();
  }

  Future<void> _exportReport(String format) async {
    if (exporting) return;
    final range = _reportRange();
    final reportEntries = _entriesInRange(range.start, range.end);
    final pdfName = ReportExporter.fileName(
      range.start,
      range.end.subtract(const Duration(days: 1)),
      'pdf',
    );
    final excelName = ReportExporter.fileName(
      range.start,
      range.end.subtract(const Duration(days: 1)),
      'xlsx',
    );
    setState(() => exporting = true);
    try {
      if (format == 'pdf') {
        final bytes = await ReportExporter.createPdf(
          transactions: reportEntries,
          start: range.start,
          end: range.end.subtract(const Duration(days: 1)),
          currencySymbol: currencySymbol(
            DBHelper.currentUser == null
                ? 'INR'
                : '${(await DBHelper.getProfile())['currency'] ?? 'INR'}',
          ),
        );
        await Printing.layoutPdf(onLayout: (_) async => bytes, name: pdfName);
      } else if (format == 'excel') {
        final currency =
            '${(await DBHelper.getProfile())['currency'] ?? 'INR'}';
        final bytes = ReportExporter.createExcel(
          transactions: reportEntries,
          start: range.start,
          end: range.end.subtract(const Duration(days: 1)),
          currencyCode: currency,
        );
        await ReportExporter.shareExcel(bytes, excelName);
      } else {
        final currency =
            '${(await DBHelper.getProfile())['currency'] ?? 'INR'}';
        final pdf = await ReportExporter.createPdf(
          transactions: reportEntries,
          start: range.start,
          end: range.end.subtract(const Duration(days: 1)),
          currencySymbol: currencySymbol(currency),
        );
        final excel = ReportExporter.createExcel(
          transactions: reportEntries,
          start: range.start,
          end: range.end.subtract(const Duration(days: 1)),
          currencyCode: currency,
        );
        await ReportExporter.shareReports(
          pdf: pdf,
          excel: excel,
          pdfName: pdfName,
          excelName: excelName,
        );
      }
    } catch (e) {
      if (mounted) toast('Could not export report: $e', error: true);
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  Widget _reportsPage() {
    final range = _reportRange();
    final rangeEntries = _entriesInRange(range.start, range.end);
    final key = monthKey(reportMonth);
    final monthEntries = entries.where((e) {
      final d = _parseCalendarDate(e['date']);
      return d != null && monthKey(d) == key;
    }).toList();
    final reportIncome = _sum(rangeEntries.where((e) => e['type'] == 'Income'));
    final reportExpense = _sum(
      rangeEntries.where((e) => e['type'] != 'Income'),
    );
    final net = reportIncome - reportExpense;
    final monthlyIncome = _sum(
      monthEntries.where((e) => e['type'] == 'Income'),
    );
    final monthlyExpense = _sum(
      monthEntries.where((e) => e['type'] != 'Income'),
    );
    final previous = DateTime(reportMonth.year, reportMonth.month - 1);
    final previousKey = monthKey(previous);
    final previousEntries = entries.where((e) {
      final d = _parseCalendarDate(e['date']);
      return d != null && monthKey(d) == previousKey;
    }).toList();
    final previousIncome = _sum(
      previousEntries.where((e) => e['type'] == 'Income'),
    );
    final previousExpense = _sum(
      previousEntries.where((e) => e['type'] != 'Income'),
    );

    final categoryTotals = <String, double>{};
    for (final e in rangeEntries.where((e) => e['type'] != 'Income')) {
      final category = '${e['category']}';
      categoryTotals[category] =
          (categoryTotals[category] ?? 0) + (e['amount'] as num).toDouble();
    }
    final categories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
      children: [
        const Text(
          'Financial reports',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: deepPurple,
          ),
        ),
        const Text(
          'Export real transactions for any date range.',
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final periodField = SizedBox(
              height: 56,
              child: DropdownButtonFormField<String>(
                initialValue: reportPeriod,
                isExpanded: true,
                menuMaxHeight: math.min(
                  280,
                  MediaQuery.sizeOf(context).height * .4,
                ),
                decoration: _dropdownDecoration(labelText: 'Report period')
                    .copyWith(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                items: const ['Daily', 'Weekly', 'Monthly', 'Yearly', 'Custom']
                    .map(
                      (period) =>
                          DropdownMenuItem(value: period, child: Text(period)),
                    )
                    .toList(),
                onChanged: (period) async {
                  if (period == null) return;
                  setState(() => reportPeriod = period);
                  if (period == 'Custom') await _pickReportDate();
                },
              ),
            );
            final dateRangeButton = SizedBox(
              height: 56,
              child: TextButton.icon(
                onPressed: _pickReportDate,
                icon: const Icon(Icons.calendar_month, color: green),
                label: Text(
                  '${DateFormat('dd MMM').format(range.start)} – '
                  '${DateFormat('dd MMM yyyy').format(range.end.subtract(const Duration(days: 1)))}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: deepPurple,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  alignment: Alignment.centerLeft,
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            );
            if (constraints.maxWidth < 460) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  periodField,
                  const SizedBox(height: 8),
                  dateRangeButton,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: periodField),
                const SizedBox(width: 8),
                Expanded(child: dateRangeButton),
              ],
            );
          },
        ),
        const SizedBox(height: 8),
        if (exporting)
          const LinearProgressIndicator(color: green)
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _exportReport('pdf'),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Export PDF'),
              ),
              OutlinedButton.icon(
                onPressed: () => _exportReport('excel'),
                icon: const Icon(Icons.table_view_outlined),
                label: const Text('Export Excel'),
              ),
              FilledButton.tonalIcon(
                onPressed: () => _exportReport('share'),
                icon: const Icon(Icons.share_outlined),
                label: const Text('Share report'),
              ),
            ],
          ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _summary('Income', reportIncome, green, Icons.south_west),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: _summary('Expenses', reportExpense, red, Icons.north_east),
            ),
          ],
        ),
        const SizedBox(height: 11),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Remaining balance / savings',
                style: TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 5),
              Text(
                cash.format(net),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: net >= 0 ? green : red,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Selected period ${DateFormat('dd MMM yyyy').format(range.start)} to '
                '${DateFormat('dd MMM yyyy').format(range.end.subtract(const Duration(days: 1)))}. '
                'Selected month: ${cash.format(monthlyIncome - monthlyExpense)} '
                '(income ${cash.format(monthlyIncome)}, '
                'expenses ${cash.format(monthlyExpense)}). Previous month: '
                '${cash.format(previousIncome - previousExpense)} '
                '(income ${cash.format(previousIncome)}, '
                'expenses ${cash.format(previousExpense)})',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _section('Category breakdown', 'Selected period'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: categories.isEmpty
              ? const EmptyState(
                  icon: Icons.category,
                  title: 'No expense categories',
                  subtitle: 'Expenses for this period will appear here.',
                )
              : Column(
                  children: [
                    for (var i = 0; i < categories.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: chartColors[i % chartColors.length],
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                categories[i].key,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                            Text(
                              cash.format(categories[i].value),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const Divider(),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Highest spending: ${categories.first.key}',
                        style: const TextStyle(
                          color: deepPurple,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        _section('Budget usage', 'Selected month'),
        const SizedBox(height: 8),
        if (reportBudgets.isEmpty)
          const EmptyState(
            icon: Icons.pie_chart_outline,
            title: 'No budgets for this month',
            subtitle:
                'Set a category budget to compare it with actual spending.',
          )
        else
          ...reportBudgets.map((b) {
            final limit = (b['amount'] as num).toDouble();
            final spent = monthEntries
                .where(
                  (e) =>
                      e['type'] != 'Income' &&
                      '${e['category']}' == '${b['category']}',
                )
                .fold<double>(
                  0,
                  (sum, e) => sum + (e['amount'] as num).toDouble(),
                );
            final ratio = limit <= 0 ? 0.0 : spent / limit;
            final over = spent > limit;
            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${b['category']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          '${_formatExactCurrency(spent)} / ${_formatExactCurrency(limit)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            color: over ? red : deepPurple,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: ratio.clamp(0.0, 1.0).toDouble(),
                      minHeight: 8,
                      color: over ? red : (ratio >= .8 ? orange : green),
                      backgroundColor: pageBg,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      over
                          ? 'Over budget by ${_formatExactCurrency(spent - limit)}'
                          : '${_formatExactCurrency(limit - spent)} remaining',
                      style: TextStyle(color: over ? red : green, fontSize: 10),
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 16),
        _section('Transactions', 'Selected period'),
        const SizedBox(height: 8),
        if (rangeEntries.isEmpty)
          const EmptyState(
            icon: Icons.receipt_long,
            title: 'No transactions for this period',
            subtitle: 'Choose another date range or add a transaction.',
          )
        else
          ...rangeEntries.map(_entryTile),
      ],
    );
  }

  Widget _budgetPage() => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(18),
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => setState(() => tab = 0),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Dashboard'),
        ),
      ),
      const Text(
        'Monthly budgets',
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.bold,
          color: deepPurple,
        ),
      ),
      const Text(
        'Set category limits and monitor your spending.',
        style: TextStyle(color: Colors.grey, fontSize: 12),
      ),
      const SizedBox(height: 15),
      FilledButton.icon(
        onPressed: _addBudget,
        icon: const Icon(Icons.add),
        label: const Text('Set category budget'),
        style: FilledButton.styleFrom(
          backgroundColor: purple,
          padding: const EdgeInsets.all(14),
        ),
      ),
      const SizedBox(height: 14),
      if (budgets.isEmpty)
        const EmptyState(
          icon: Icons.pie_chart_outline,
          title: 'No budgets set',
          subtitle: 'Create a monthly budget to track spending.',
        )
      else
        ...budgets.map(_budgetTile),
    ],
  );

  Widget _budgetTile(Map<String, dynamic> b) {
    final spent = _spentFor(b['category']);
    final limit = (b['amount'] as num).toDouble();
    final p = limit <= 0 ? 0.0 : (spent / limit).clamp(0.0, 1.0).toDouble();
    final over = spent > limit;
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${b['category']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Flexible(
                child: Text(
                  '${_formatExactCurrency(spent)} / ${_formatExactCurrency(limit)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 10,
                    color: over ? red : deepPurple,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Delete budget',
                onPressed: () async {
                  final ok = await _run(() async {
                    await DBHelper.deleteBudget(b['id'] as int);
                  }, failure: 'Could not delete budget');
                  if (!ok) return;
                  await refreshAll();
                  SoundService.instance.play(SoundKind.delete);
                  if (mounted) toast('Budget deleted');
                },
                icon: const Icon(Icons.delete, color: red, size: 19),
              ),
            ],
          ),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: p),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 10,
                color: over ? red : purple,
                backgroundColor: pageBg,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              over
                  ? 'Over budget by ${_formatExactCurrency(spent - limit)}'
                  : '${_formatExactCurrency(limit - spent)} remaining',
              style: TextStyle(color: over ? red : green, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addBudget() async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const BudgetDialog(),
    );
    if (data == null) return;
    final ok = await _run(() async {
      await DBHelper.saveBudget(
        category: data['category'],
        amount: data['amount'],
        month: monthKey(DateTime.now()),
      );
    }, failure: 'Could not save budget');
    if (!ok) return;
    await refreshAll();
    if (mounted) toast('Budget saved');
  }

  Widget _goalsPage() => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(18),
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => setState(() => tab = 0),
          icon: const Icon(Icons.arrow_back),
          label: const Text('Dashboard'),
        ),
      ),
      const Text(
        'Savings goals',
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.bold,
          color: deepPurple,
        ),
      ),
      const Text(
        'Create targets and track your savings progress.',
        style: TextStyle(color: Colors.grey, fontSize: 12),
      ),
      const SizedBox(height: 15),
      FilledButton.icon(
        onPressed: _addGoal,
        icon: const Icon(Icons.add),
        label: const Text('Create savings goal'),
        style: FilledButton.styleFrom(
          backgroundColor: purple,
          padding: const EdgeInsets.all(14),
        ),
      ),
      const SizedBox(height: 14),
      if (goals.isEmpty)
        const EmptyState(
          icon: Icons.savings,
          title: 'No savings goals',
          subtitle: 'Create a target for something you want to save for.',
        )
      else
        ...goals.map(_goalTile),
    ],
  );

  Widget _goalTile(Map<String, dynamic> g) {
    final target = (g['target'] as num).toDouble();
    final saved = (g['saved'] as num).toDouble();
    final p = target <= 0 ? 0.0 : (saved / target).clamp(0.0, 1.0).toDouble();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.flag, color: purple, size: 22),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  '${g['title']}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Add savings',
                onPressed: () => _addSavings(g),
                icon: const Icon(Icons.add, color: purple),
              ),
              IconButton(
                tooltip: 'Delete goal',
                onPressed: () async {
                  final ok = await _run(() async {
                    await DBHelper.deleteGoal(g['id'] as int);
                  }, failure: 'Could not delete goal');
                  if (!ok) return;
                  await refreshAll();
                  SoundService.instance.play(SoundKind.delete);
                  if (mounted) toast('Goal deleted');
                },
                icon: const Icon(Icons.delete, color: red),
              ),
            ],
          ),
          const SizedBox(height: 11),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: p),
            duration: const Duration(milliseconds: 800),
            builder: (_, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 11,
                color: green,
                backgroundColor: pageBg,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                cash.format(saved),
                style: const TextStyle(
                  color: green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                'Target ${cash.format(target)}',
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ),
          if (g['deadline'] != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Target date: ${dateLabel(g['deadline'])}',
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _addGoal() async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => const GoalDialog(),
    );
    if (data == null) return;
    final ok = await _run(() async {
      await DBHelper.insertGoal({...data, 'saved': 0.0});
    }, failure: 'Could not create goal');
    if (!ok) return;
    await refreshAll();
    if (mounted) toast('Savings goal created');
  }

  Future<void> _addSavings(Map<String, dynamic> goal) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => SavingsAmountDialog(goalTitle: '${goal['title']}'),
    );
    if (amount == null) return;
    final ok = await _run(() async {
      await DBHelper.updateGoal(goal['id'] as int, {
        ...goal,
        'saved': (goal['saved'] as num).toDouble() + amount,
      });
    }, failure: 'Could not update savings');
    if (!ok) return;
    await refreshAll();
    if (mounted) toast('Savings updated');
  }
}

/// Dialog that owns (and disposes) its own text controller, so closing it
/// can never touch a disposed controller.
class SavingsAmountDialog extends StatefulWidget {
  final String goalTitle;
  const SavingsAmountDialog({super.key, required this.goalTitle});
  @override
  State<SavingsAmountDialog> createState() => _SavingsAmountDialogState();
}

class _SavingsAmountDialogState extends State<SavingsAmountDialog> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _submit() {
    final v = double.tryParse(controller.text.trim());
    if (v != null && v > 0) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Add to ${widget.goalTitle}'),
    content: TextField(
      controller: controller,
      autofocus: true,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onSubmitted: (_) => _submit(),
      decoration: const InputDecoration(
        labelText: 'Amount to save',
        prefixText: '₹ ',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Add savings')),
    ],
  );
}

/// Small gold pill showing the live coin balance (app bar).
class CoinChip extends StatelessWidget {
  final int coins;
  const CoinChip({super.key, required this.coins});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(5, 4, 10, 4),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF3CF),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CoinIcon(size: 20),
        const SizedBox(width: 5),
        RollingCount(
          value: coins,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: goldText,
          ),
        ),
      ],
    ),
  );
}

/// Money counter that animates smoothly from its previous value to the new one.
class RollingMoney extends StatelessWidget {
  final double value;
  final TextStyle style;
  final Alignment alignment;
  const RollingMoney({
    super.key,
    required this.value,
    required this.style,
    this.alignment = Alignment.centerLeft,
  });
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value),
    duration: const Duration(milliseconds: 950),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(cash.format(v), style: style),
    ),
  );
}

/// Integer counter (coins) that animates between values.
class RollingCount extends StatelessWidget {
  final int value;
  final TextStyle style;
  const RollingCount({super.key, required this.value, required this.style});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<int>(
    tween: IntTween(begin: 0, end: value),
    duration: const Duration(milliseconds: 900),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => Text('$v', style: style),
  );
}

class DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final double progress;
  final int? selected;
  DonutPainter({
    required this.values,
    required this.colors,
    this.progress = 1,
    this.selected,
  });
  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    if (total <= 0) return;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    var start = -math.pi / 2;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.shortestSide / 2 - 16,
    );
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * math.pi * progress;
      final isSel = i == selected;
      paint
        ..strokeWidth = isSel ? 24 : 18
        ..color = (selected != null && !isSel)
            ? colors[i % colors.length].withValues(alpha: .35)
            : colors[i % colors.length];
      canvas.drawArc(rect, start, math.max(0.0, sweep - .03), false, paint);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant DonutPainter old) =>
      old.progress != progress ||
      old.selected != selected ||
      !listEquals(old.values, values);
}

class EntrySheet extends StatefulWidget {
  final Map<String, dynamic>? entry;
  const EntrySheet({super.key, this.entry});
  @override
  State<EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<EntrySheet> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController title, amount;
  String type = 'Expense', category = 'Food', payment = 'Cash';
  DateTime date = _calendarDate(DateTime.now());
  bool saving = false;
  final expenseCats = [
    'Food',
    'Shopping',
    'Travel',
    'Health',
    'Education',
    'Bills',
    'Entertainment',
    'Rent',
    'Other',
  ];
  final incomeCats = [
    'Salary',
    'Freelance',
    'Business',
    'Investment',
    'Gift',
    'Other',
  ];
  static const paymentIcons = <String, IconData>{
    'Cash': Icons.payments,
    'UPI': Icons.qr_code_2_rounded,
    'Online': Icons.language_rounded,
    'Card': Icons.credit_card_rounded,
    'COD': Icons.local_shipping,
  };
  List<String> get paymentTypes => paymentIcons.keys.toList();

  /// Maps older saved labels (e.g. "UPI (manual record)") to the new list so
  /// editing old transactions never breaks the dropdown.
  static String normalizePayment(String? raw) {
    final v = (raw ?? '').toLowerCase();
    if (v.contains('delivery') || v == 'cod') return 'COD';
    if (v.contains('upi')) return 'UPI';
    if (v.contains('card')) return 'Card';
    if (v.contains('online')) return 'Online';
    return 'Cash';
  }

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    title = TextEditingController(text: e?['title']?.toString() ?? '');
    amount = TextEditingController(text: e?['amount']?.toString() ?? '');
    type = e?['type']?.toString() ?? 'Expense';
    category = e?['category']?.toString() ?? 'Food';
    payment = normalizePayment(e?['payment_method']?.toString());
    if (e != null) {
      final parsedDate = _parseCalendarDate(e['date']);
      if (parsedDate != null) date = _calendarDate(parsedDate);
    }
  }

  @override
  void dispose() {
    title.dispose();
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cats = type == 'Income' ? incomeCats : expenseCats;
    if (!cats.contains(category)) category = cats.first;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * .92,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(27)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.black12,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  widget.entry == null
                      ? 'Add transaction'
                      : 'Update transaction',
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: deepPurple,
                  ),
                ),
                const SizedBox(height: 17),
                Row(
                  children: [
                    Expanded(child: _typeButton('Expense', red)),
                    const SizedBox(width: 10),
                    Expanded(child: _typeButton('Income', green)),
                  ],
                ),
                const SizedBox(height: 15),
                _label('Transaction title'),
                TextFormField(
                  controller: title,
                  textCapitalization: TextCapitalization.sentences,
                  maxLength: 55,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: _decoration(
                    'e.g. Grocery shopping',
                    Icons.edit_note,
                  ).copyWith(counterText: ''),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Enter a title' : null,
                ),
                const SizedBox(height: 12),
                _label('Amount'),
                TextFormField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  decoration: _decoration('Enter amount', Icons.currency_rupee),
                  validator: (v) {
                    final n = _parseAmount(v ?? '');
                    if (n == null || n <= 0) {
                      return 'Enter a valid amount';
                    }
                    if (n > 1000000000) return 'Amount is too large';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _label('Category'),
                LayoutBuilder(
                  builder: (context, constraints) => InputDecorator(
                    decoration: _dropdownDecoration(
                      hintText: 'Choose category',
                      icon: Icons.category,
                    ),
                    child: DropdownButton<String>(
                      value: category,
                      isExpanded: true,
                      menuWidth: constraints.maxWidth,
                      menuMaxHeight: math.min(
                        216,
                        MediaQuery.sizeOf(context).height * .30,
                      ),
                      itemHeight: 48,
                      borderRadius: BorderRadius.circular(14),
                      dropdownColor: Colors.white,
                      underline: const SizedBox.shrink(),
                      icon: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: green,
                      ),
                      style: const TextStyle(
                        color: deepPurple,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      items: cats
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                ),
                                child: Text(v, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => category = v);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _label('Payment method (record only)'),
                DropdownButtonFormField<String>(
                  initialValue: payment,
                  isExpanded: true,
                  menuMaxHeight: 280,
                  borderRadius: BorderRadius.circular(14),
                  dropdownColor: Colors.white,
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: green,
                  ),
                  style: const TextStyle(
                    color: deepPurple,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: _dropdownDecoration(
                    hintText: 'Choose payment method',
                    icon: Icons.payments,
                  ),
                  items: paymentTypes
                      .map(
                        (v) => DropdownMenuItem(
                          value: v,
                          child: Row(
                            children: [
                              Icon(paymentIcons[v], size: 18, color: green),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(v, overflow: TextOverflow.ellipsis),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => payment = v);
                  },
                ),
                const SizedBox(height: 12),
                _label('Date'),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_month, color: green),
                    label: Text(
                      DateFormat('dd MMM yyyy').format(date),
                      style: const TextStyle(color: deepPurple),
                    ),
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                      alignment: Alignment.centerLeft,
                      backgroundColor: pageBg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 19),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: purple,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: saving
                          ? const SizedBox(
                              key: ValueKey('busy'),
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              widget.entry == null
                                  ? 'Save transaction'
                                  : 'Update transaction',
                              key: const ValueKey('label'),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeButton(String value, Color color) {
    final selected = type == value;
    return InkWell(
      borderRadius: BorderRadius.circular(13),
      onTap: () => setState(() {
        type = value;
        category = value == 'Income' ? 'Salary' : 'Food';
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: .12) : pageBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: selected ? color : Colors.transparent),
        ),
        child: Center(
          child: Text(
            value,
            style: TextStyle(color: color, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Widget _label(String s) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Text(
      s,
      style: const TextStyle(
        fontWeight: FontWeight.w600,
        fontSize: 12,
        color: deepPurple,
      ),
    ),
  );
  InputDecoration _decoration(String hint, IconData icon) => InputDecoration(
    hintText: hint,
    prefixIcon: Icon(icon, color: purple, size: 19),
    filled: true,
    fillColor: pageBg,
    contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: BorderSide.none,
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(13),
      borderSide: const BorderSide(color: purple),
    ),
  );

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _calendarDate(date),
      currentDate: _calendarDate(DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 366)),
      builder: (context, child) {
        final theme = Theme.of(context);
        return Theme(
          data: theme.copyWith(
            datePickerTheme: theme.datePickerTheme.copyWith(
              dayForegroundColor: WidgetStateProperty.resolveWith(
                (states) =>
                    states.contains(WidgetState.selected) ? Colors.white : null,
              ),
              dayBackgroundColor: WidgetStateProperty.resolveWith(
                (states) =>
                    states.contains(WidgetState.selected) ? green : null,
              ),
              dayOverlayColor: const WidgetStatePropertyAll(Colors.transparent),
              todayForegroundColor: const WidgetStatePropertyAll(green),
              todayBackgroundColor: const WidgetStatePropertyAll(
                Colors.transparent,
              ),
              todayBorder: const BorderSide(color: green),
            ),
          ),
          child: child!,
        );
      },
    );
    if (d != null) setState(() => date = _calendarDate(d));
  }

  Future<void> _save() async {
    if (saving) return; // blocks duplicate submissions
    if (!formKey.currentState!.validate()) return;
    final amountValue = _parseAmount(amount.text);
    if (amountValue == null) {
      formKey.currentState!.validate();
      return;
    }
    SoundService.instance.play(SoundKind.click);
    setState(() => saving = true);
    try {
      final data = <String, dynamic>{
        'title': title.text.trim(),
        'amount': amountValue,
        'category': category,
        'date': _calendarDate(date).toIso8601String(),
        'type': type,
        'payment_method': payment,
      };
      if (widget.entry == null) {
        data['id'] = await DBHelper.insertTask(data);
      } else {
        final id = widget.entry!['id'] as int;
        await DBHelper.updateTask(id, data);
        data['id'] = id;
      }
      // Only reached when the database write succeeded.
      if (mounted) Navigator.pop(context, data);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e'), backgroundColor: red),
      );
    }
  }
}

class BudgetDialog extends StatefulWidget {
  const BudgetDialog({super.key});
  @override
  State<BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<BudgetDialog> {
  final formKey = GlobalKey<FormState>();
  final amount = TextEditingController();
  String category = 'Food';
  final categories = [
    'Food',
    'Shopping',
    'Travel',
    'Health',
    'Education',
    'Bills',
    'Entertainment',
    'Rent',
    'Other',
  ];
  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Set monthly budget'),
    content: Form(
      key: formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: category,
            isExpanded: true,
            menuMaxHeight: math.min(
              280,
              MediaQuery.sizeOf(context).height * .4,
            ),
            borderRadius: BorderRadius.circular(14),
            dropdownColor: Colors.white,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: green),
            style: const TextStyle(
              color: deepPurple,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            decoration: _dropdownDecoration(
              labelText: 'Category',
              icon: Icons.category,
            ),
            items: categories
                .map(
                  (v) => DropdownMenuItem(
                    value: v,
                    child: Text(v, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => category = v);
            },
          ),
          TextFormField(
            controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: const InputDecoration(
              labelText: 'Monthly limit',
              prefixText: '₹ ',
            ),
            validator: (value) {
              final parsed = _parseAmount(value ?? '');
              if (parsed == null || parsed <= 0) {
                return 'Enter a valid amount';
              }
              return null;
            },
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (!formKey.currentState!.validate()) return;
          final parsed = _parseAmount(amount.text);
          if (parsed == null) return;
          Navigator.pop(context, {'category': category, 'amount': parsed});
        },
        child: const Text('Save'),
      ),
    ],
  );
}

class GoalDialog extends StatefulWidget {
  const GoalDialog({super.key});
  @override
  State<GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<GoalDialog> {
  final title = TextEditingController(), target = TextEditingController();
  DateTime? deadline;
  @override
  void dispose() {
    title.dispose();
    target.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Create savings goal'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: title,
          decoration: const InputDecoration(labelText: 'Goal name'),
        ),
        TextField(
          controller: target,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Target amount',
            prefixText: '₹ ',
          ),
        ),
        TextButton.icon(
          onPressed: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: DateTime.now().add(const Duration(days: 90)),
              firstDate: DateTime.now(),
              lastDate: DateTime(2100),
            );
            if (d != null) setState(() => deadline = d);
          },
          icon: const Icon(Icons.event, color: green),
          label: Text(
            deadline == null
                ? 'Optional target date'
                : DateFormat('dd MMM yyyy').format(deadline!),
          ),
          style: TextButton.styleFrom(
            backgroundColor: pageBg,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          final n = double.tryParse(target.text);
          if (title.text.trim().isNotEmpty && n != null && n > 0) {
            Navigator.pop(context, {
              'title': title.text.trim(),
              'target': n,
              'deadline': deadline?.toIso8601String(),
            });
          }
        },
        child: const Text('Create'),
      ),
    ],
  );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 25),
    child: Column(
      children: [
        Icon(icon, color: purple, size: 39),
        const SizedBox(height: 9),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: deepPurple,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.grey, fontSize: 11),
        ),
      ],
    ),
  );
}

String dateLabel(dynamic v) {
  final d = _parseCalendarDate(v);
  return d == null ? '$v' : DateFormat('dd MMM yy').format(d);
}

IconData categoryIcon(String c) {
  switch (c.toLowerCase()) {
    case 'food':
      return Icons.restaurant;
    case 'shopping':
      return Icons.shopping_bag;
    case 'travel':
      return Icons.directions_car;
    case 'salary':
      return Icons.work;
    case 'health':
      return Icons.favorite;
    case 'education':
      return Icons.school;
    case 'bills':
      return Icons.receipt_long;
    case 'entertainment':
      return Icons.movie;
    case 'freelance':
      return Icons.laptop;
    case 'rent':
      return Icons.home;
    case 'business':
      return Icons.storefront;
    case 'investment':
      return Icons.trending_up;
    case 'gift':
      return Icons.card_giftcard;
    default:
      return Icons.category;
  }
}
