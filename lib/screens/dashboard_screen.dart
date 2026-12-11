import 'package:confetti/confetti.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_categories.dart';
import '../core/app_colors.dart';
import '../core/app_spacing.dart';
import '../core/app_text_styles.dart';
import '../core/badges.dart';
import '../core/quick_add_parser.dart';
import '../core/responsive.dart';
import '../models/entry.dart';
import '../providers/auth_provider.dart';
import '../providers/entry_provider.dart';
import '../providers/theme_provider.dart';
import 'category_summary_screen.dart';
import 'entry_form_screen.dart';
import 'profile_screen.dart';
import '../widgets/user_avatar.dart';

final _money = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹ ',
  decimalDigits: 2,
);
final _dateFmt = DateFormat('dd MMM yyyy');

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

String _dayLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return _dateFmt.format(d);
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _filter = 'All'; // All | Home | Work
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  final _search = TextEditingController();
  String _query = '';
  final _quick = TextEditingController();
  final _confetti = ConfettiController(duration: const Duration(seconds: 2));
  int? _prevUnlocked;

  @override
  void dispose() {
    _search.dispose();
    _quick.dispose();
    _confetti.dispose();
    super.dispose();
  }

  Future<void> _quickAdd() async {
    final provider = context.read<EntryProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final entry = QuickAddParser.parse(
      _quick.text,
      defaultType: _filter == 'Work' ? 'Work' : 'Home',
    );
    if (entry == null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          content: Text('Include an amount, e.g. "lunch 120"'),
        ));
      return;
    }
    try {
      await provider.add(entry);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Could not add: $e')));
      return;
    }
    if (!mounted) return;
    _quick.clear();
    FocusScope.of(context).unfocus();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(
          'Added ${entry.title}  ${_money.format(entry.amount)}  •  ${entry.category}  •  ${entry.type}',
        ),
      ));
  }

  List<Object> _rows(List<Entry> list) {
    final rows = <Object>[];
    String? last;
    for (final e in list) {
      final k = _dayLabel(e.date);
      if (k != last) {
        rows.add(k);
        last = k;
      }
      rows.add(e);
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser ?? '';
    final p = context.watch<EntryProvider>();
    final type = _filter == 'All' ? null : _filter;
    final now = DateTime.now();
    final isCurrentMonth = _month.year == now.year && _month.month == now.month;
    final monthEntries = p.entries
        .where((e) => e.date.year == _month.year && e.date.month == _month.month)
        .toList();
    final scoped = type == null
        ? monthEntries
        : monthEntries.where((e) => e.type == type).toList();
    final q = _query.trim().toLowerCase();
    final list = q.isEmpty
        ? scoped
        : scoped
        .where((e) =>
    e.title.toLowerCase().contains(q) ||
        e.category.toLowerCase().contains(q))
        .toList();
    final typeEntries = type == null ? p.entries : p.byType(type);
    double sumOf(Iterable<Entry> l) => l.fold(0.0, (a, e) => a + e.amount);
    final totals = <String, double>{};
    for (final e in scoped) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    final rows = _rows(list);

    // Celebrate when a new badge unlocks (not on first load).
    if (!p.loading) {
      final unlocked = badgeList(p.entries, p.budget, p.monthSpent)
          .where((b) => b.$3)
          .length;
      if (_prevUnlocked != null && unlocked > _prevUnlocked!) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _confetti.play();
        });
      }
      _prevUnlocked = unlocked;
    }

    final pad = Responsive.pagePadding(context);
    final name =
    user.isEmpty ? '' : user[0].toUpperCase() + user.substring(1);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add expense'),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                EntryFormScreen(initialType: _filter == 'Work' ? 'Work' : 'Home'),
          ),
        ),
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(pad, AppSpacing.md, pad, 0),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          _Header(greeting: _greeting(), name: name),
                          const SizedBox(height: AppSpacing.sm),
                          _MonthBar(
                            month: _month,
                            onChanged: (m) => setState(() => _month = m),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _BalanceCard(
                            label: _filter == 'All'
                                ? 'Total spending'
                                : '$_filter spending',
                            total: sumOf(scoped),
                            home: sumOf(monthEntries.where((e) => e.type == 'Home')),
                            work: sumOf(monthEntries.where((e) => e.type == 'Work')),
                            count: scoped.length,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (isCurrentMonth) ...[
                            _BudgetCard(
                              spent: p.monthSpent,
                              budget: p.budget,
                              onEdit: () => _editBudget(context, p),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _MoodPet(spent: p.monthSpent, budget: p.budget),
                            const SizedBox(height: AppSpacing.md),
                            _StreakCard(
                              entries: p.entries,
                              budget: p.budget,
                              monthSpent: p.monthSpent,
                            ),
                            if (p.entries.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.md),
                              _InsightsCard(entries: p.entries, budget: p.budget),
                            ],
                          ],
                          const SizedBox(height: AppSpacing.md),
                          _FilterPills(
                            value: _filter,
                            onChanged: (v) => setState(() => _filter = v),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          if (totals.isNotEmpty) ...[
                            _ChartCard(totals: totals, entries: typeEntries),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          _QuickAddBar(controller: _quick, onSubmit: _quickAdd),
                          const SizedBox(height: AppSpacing.md),
                          if (monthEntries.isNotEmpty) ...[
                            TextField(
                              controller: _search,
                              onChanged: (v) => setState(() => _query = v),
                              decoration: InputDecoration(
                                hintText: 'Search by title or category',
                                prefixIcon: const Icon(Icons.search_rounded),
                                suffixIcon: _query.isEmpty
                                    ? null
                                    : IconButton(
                                  icon: const Icon(Icons.close_rounded),
                                  onPressed: () {
                                    _search.clear();
                                    setState(() => _query = '');
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                          ],
                          if (rows.isNotEmpty)
                            const Padding(
                              padding: EdgeInsets.only(bottom: AppSpacing.xs),
                              child: Text('Expenses', style: AppTextStyles.title),
                            ),
                        ]),
                      ),
                    ),
                    if (p.loading)
                      const SliverToBoxAdapter(child: _LoadingState())
                    else if (p.error != null)
                      SliverToBoxAdapter(
                        child: _ErrorState(
                          message: p.error!,
                          onRetry: () => p.load(),
                        ),
                      )
                    else if (rows.isEmpty)
                        SliverToBoxAdapter(child: _EmptyState(filter: _filter))
                      else
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(pad, 0, pad, 100),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                                  (context, i) {
                                final r = rows[i];
                                if (r is String) return _DayHeader(label: r);
                                return _EntryTile(entry: r as Entry, index: i);
                              },
                              childCount: rows.length,
                            ),
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              numberOfParticles: 25,
              gravity: 0.25,
              colors: [
                context.accent,
                AppColors.secondary,
                AppColors.warning,
                Color(0xFFEC4899),
                Color(0xFF0EA5E9),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String greeting;
  final String name;
  const _Header({required this.greeting, required this.name});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$greeting 👋', style: AppTextStyles.subtitle),
              const SizedBox(height: 2),
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headline.copyWith(fontSize: 26)),
            ],
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Appearance',
          icon: const Icon(Icons.palette_rounded),
          onPressed: () => showThemeSheet(context),
        ),
        const SizedBox(width: AppSpacing.sm),
        IconButton.filledTonal(
          tooltip: 'Category summary',
          icon: const Icon(Icons.pie_chart_rounded),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CategorySummaryScreen()),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'profile') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            } else if (v == 'logout') {
              context.read<AuthProvider>().logout();
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: 'profile',
              child: Row(
                children: [
                  Icon(Icons.person_rounded),
                  SizedBox(width: 8),
                  Text('Profile'),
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
          child: UserAvatar(radius: 22, name: name),
        ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  final String label;
  final double total;
  final double home;
  final double work;
  final int count;
  const _BalanceCard({
    required this.label,
    required this.total,
    required this.home,
    required this.work,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final sum = home + work;
    final homeRatio = sum == 0 ? 0.0 : (home / sum).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppColors.heroOf(context),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: context.accent.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label,
                    style: AppTextStyles.subtitle
                        .copyWith(color: Colors.white70)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$count ${count == 1 ? 'entry' : 'entries'}',
                  style: AppTextStyles.caption.copyWith(
                      color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: total),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                _money.format(v),
                style: AppTextStyles.amount.copyWith(fontSize: 36),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 8,
              color: AppColors.secondary.withValues(alpha: 0.9),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: homeRatio,
                child: Container(color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              _Legend(
                  color: Colors.white,
                  text: 'Home  ${_money.format(home)}'),
              const Spacer(),
              _Legend(
                  color: AppColors.secondary,
                  text: 'Work  ${_money.format(work)}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;
  const _Legend({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(text,
            style: AppTextStyles.caption.copyWith(color: Colors.white70)),
      ],
    );
  }
}

class _FilterPills extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const _FilterPills({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const items = [
      ('All', Icons.apps_rounded),
      ('Home', Icons.home_rounded),
      ('Work', Icons.work_rounded),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Row(
        children: [
          for (final it in items)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(it.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: value == it.$1
                        ? context.accent
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(it.$2,
                          size: 18,
                          color: value == it.$1
                              ? Colors.white
                              : AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                        it.$1,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: value == it.$1
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatefulWidget {
  final Map<String, double> totals;
  final List<Entry> entries;
  const _ChartCard({required this.totals, required this.entries});

  @override
  State<_ChartCard> createState() => _ChartCardState();
}

class _ChartCardState extends State<_ChartCard> {
  int _mode = 0; // 0 = category donut, 1 = last 7 days
  int _touched = -1;

  List<double> _last7() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      return widget.entries
          .where((e) =>
      e.date.year == day.year &&
          e.date.month == day.month &&
          e.date.day == day.day)
          .fold(0.0, (a, e) => a + e.amount);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Spending insights', style: AppTextStyles.title),
              ),
              SegmentedButton<int>(
                showSelectedIcon: false,
                style: SegmentedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                segments: const [
                  ButtonSegment(value: 0, label: Text('Category')),
                  ButtonSegment(value: 1, label: Text('7 days')),
                ],
                selected: {_mode},
                onSelectionChanged: (s) => setState(() {
                  _mode = s.first;
                  _touched = -1;
                }),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _mode == 0 ? _donut() : _bars(),
          ),
        ],
      ),
    );
  }

  Widget _donut() {
    final totals = widget.totals;
    final keys = totals.keys.toList()
      ..sort((a, b) => totals[b]!.compareTo(totals[a]!));
    final sum = totals.values.fold(0.0, (a, b) => a + b);
    final centerText = (_touched >= 0 && _touched < keys.length)
        ? _money.format(totals[keys[_touched]]!)
        : _money.format(sum);
    final centerLabel = (_touched >= 0 && _touched < keys.length)
        ? keys[_touched]
        : 'Total';

    return Row(
      key: const ValueKey('donut'),
      children: [
        SizedBox(
          width: 150,
          height: 150,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 3,
                  centerSpaceRadius: 46,
                  pieTouchData: PieTouchData(
                    touchCallback: (event, resp) {
                      final i = (!event.isInterestedForInteractions ||
                          resp == null ||
                          resp.touchedSection == null)
                          ? -1
                          : resp.touchedSection!.touchedSectionIndex;
                      if (i != _touched) setState(() => _touched = i);
                    },
                  ),
                  sections: [
                    for (var i = 0; i < keys.length; i++)
                      PieChartSectionData(
                        value: totals[keys[i]]!,
                        color: AppColors.forCategory(keys[i]),
                        radius: i == _touched ? 26 : 20,
                        showTitle: false,
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 36),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(centerLabel, style: AppTextStyles.caption),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        centerText,
                        style: AppTextStyles.title.copyWith(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            children: [
              for (final k in keys.take(5))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.forCategory(k),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(k,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.body),
                      ),
                      Text(
                        '${(totals[k]! / sum * 100).toStringAsFixed(0)}%',
                        style: AppTextStyles.caption
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bars() {
    final data = _last7();
    final now = DateTime.now();
    final maxV = data.fold(0.0, (a, b) => b > a ? b : a);
    final maxY = maxV == 0 ? 1.0 : maxV * 1.25;
    final dayFmt = DateFormat('E');

    return SizedBox(
      key: const ValueKey('bars'),
      height: 170,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceAround,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final day =
                  now.subtract(Duration(days: 6 - value.toInt()));
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(dayFmt.format(day),
                        style: AppTextStyles.caption),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, gi, rod, ri) => BarTooltipItem(
                _money.format(rod.toY),
                const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 12),
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < data.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: data[i],
                    width: 18,
                    color: i == 6 ? context.accent : context.accent.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  final String label;
  const _DayHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
      child: Text(
        label,
        style: AppTextStyles.subtitle.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  final Entry entry;
  final int index;
  const _EntryTile({required this.entry, required this.index});

  void _edit(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EntryFormScreen(entry: entry)),
    );
  }

  Future<bool> _confirm(BuildContext context) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text('"${entry.title}" will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.expense)),
          ),
        ],
      ),
    );
    return r ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forCategory(entry.category);
    final radius = BorderRadius.circular(18);
    final delay = (index > 10 ? 10 : index) * 40;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + delay),
      curve: Curves.easeOut,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(offset: Offset(0, 16 * (1 - v)), child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Dismissible(
          key: ValueKey(entry.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => _confirm(context),
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: AppSpacing.lg),
            decoration:
            BoxDecoration(color: AppColors.expense, borderRadius: radius),
            child: const Icon(Icons.delete_rounded, color: Colors.white),
          ),
          onDismissed: (_) {
            final provider = context.read<EntryProvider>();
            final messenger = ScaffoldMessenger.of(context);
            provider.remove(entry.id!);
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text('"${entry.title}" deleted'),
                  action: SnackBarAction(
                    label: 'UNDO',
                    onPressed: () => provider.add(entry),
                  ),
                ),
              );
          },
          child: Material(
            color: AppColors.surfaceOf(context),
            borderRadius: radius,
            child: InkWell(
              borderRadius: radius,
              onTap: () => _edit(context),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: AppColors.borderOf(context)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(AppCategories.icon(entry.category),
                          color: color),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.title.copyWith(fontSize: 15),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                entry.type == 'Work'
                                    ? Icons.work_rounded
                                    : Icons.home_rounded,
                                size: 13,
                                color: AppColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  '${entry.type} • ${entry.category}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 110),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          '- ${_money.format(entry.amount)}',
                          style: AppTextStyles.title.copyWith(
                              fontSize: 15, color: AppColors.expense),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String filter;
  const _EmptyState({required this.filter});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: context.accent.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.receipt_long_rounded,
                size: 44, color: context.accent),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            filter == 'All' ? 'No expenses yet' : 'No $filter expenses yet',
            style: AppTextStyles.title,
          ),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Tap "Add expense" to create your first entry.',
            textAlign: TextAlign.center,
            style: AppTextStyles.subtitle,
          ),
        ],
      ),
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.xl),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 56, color: AppColors.expense),
          const SizedBox(height: AppSpacing.md),
          Text(message, style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}


// ---------------------------------------------------------------------------
// Budget
// ---------------------------------------------------------------------------

Future<void> _editBudget(BuildContext context, EntryProvider p) async {
  final ctrl = TextEditingController(
    text: p.budget > 0 ? p.budget.toStringAsFixed(0) : '',
  );
  final result = await showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Monthly budget'),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: const InputDecoration(
          labelText: 'Amount',
          prefixText: '₹ ',
        ),
      ),
      actions: [
        if (p.budget > 0)
          TextButton(
            onPressed: () => Navigator.pop(ctx, 0.0),
            child: const Text('Remove',
                style: TextStyle(color: AppColors.expense)),
          ),
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(90, 44)),
          onPressed: () {
            final v = double.tryParse(ctrl.text.trim());
            if (v != null && v > 0) Navigator.pop(ctx, v);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (result != null) await p.setBudget(result);
}

class _BudgetCard extends StatelessWidget {
  final double spent;
  final double budget;
  final VoidCallback onEdit;
  const _BudgetCard({
    required this.spent,
    required this.budget,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final month = DateFormat('MMMM').format(DateTime.now());

    if (budget <= 0) {
      return InkWell(
        onTap: onEdit,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(context),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderOf(context)),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.savings_rounded,
                    color: AppColors.secondary),
              ),
              const SizedBox(width: AppSpacing.md),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Set a monthly budget', style: AppTextStyles.title),
                    SizedBox(height: 2),
                    Text('Track your spending against a limit.',
                        style: AppTextStyles.caption),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textSecondary),
            ],
          ),
        ),
      );
    }

    final ratio = spent / budget;
    final over = spent > budget;
    final Color color = ratio >= 1
        ? AppColors.expense
        : ratio >= 0.8
        ? AppColors.warning
        : AppColors.secondary;
    final String message = over
        ? 'Over budget by ${_money.format(spent - budget)}'
        : ratio >= 0.8
        ? 'Careful! Only ${_money.format(budget - spent)} left'
        : '${_money.format(budget - spent)} left this month';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: ratio >= 0.8 ? color.withValues(alpha: 0.6) : AppColors.borderOf(context),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('$month budget', style: AppTextStyles.title),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Edit budget',
                icon: const Icon(Icons.edit_rounded, size: 20),
                onPressed: onEdit,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, v, child) => ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 12,
                color: color,
                backgroundColor: color.withValues(alpha: 0.14),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_money.format(spent)} of ${_money.format(budget)}',
                  style: AppTextStyles.caption,
                ),
              ),
              Text('${(ratio * 100).toStringAsFixed(0)}%',
                  style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.w700, color: color)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                over
                    ? Icons.warning_amber_rounded
                    : Icons.check_circle_outline_rounded,
                size: 18,
                color: color,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(message,
                    style: AppTextStyles.subtitle.copyWith(color: color)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Smart insights
// ---------------------------------------------------------------------------

List<(IconData, String)> _buildInsights(List<Entry> all, double budget) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  DateTime day(Entry e) => DateTime(e.date.year, e.date.month, e.date.day);
  double sum(Iterable<Entry> l) => l.fold(0.0, (a, e) => a + e.amount);

  final out = <(IconData, String)>[];
  final month = all
      .where((e) => e.date.year == now.year && e.date.month == now.month)
      .toList();

  if (month.isNotEmpty) {
    final monthTotal = sum(month);
    final todayTotal = sum(all.where((e) => day(e) == today));
    final avg = monthTotal / now.day;
    out.add((
    Icons.today_rounded,
    'Today ${_money.format(todayTotal)}  •  daily average ${_money.format(avg)}',
    ));

    final cat = <String, double>{};
    for (final e in month) {
      cat[e.category] = (cat[e.category] ?? 0) + e.amount;
    }
    final top = cat.entries.reduce((a, b) => a.value >= b.value ? a : b);
    final pct = (top.value / monthTotal * 100).toStringAsFixed(0);
    out.add((
    AppCategories.icon(top.key),
    '${top.key} is your top category this month ($pct%)',
    ));

    // --- Smart advice ---
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final projected = monthTotal / now.day * daysInMonth;
    if (budget > 0) {
      out.add(projected > budget
          ? (
      Icons.insights_rounded,
      'At this pace you will spend ${_money.format(projected)} by month end, ${_money.format(projected - budget)} over budget',
      )
          : (
      Icons.insights_rounded,
      'On track: projected ${_money.format(projected)} of your ${_money.format(budget)} budget',
      ));
    } else {
      out.add((
      Icons.insights_rounded,
      'Projected month-end spending: ${_money.format(projected)}',
      ));
    }
    final weekend = sum(month.where((e) => e.date.weekday >= 6));
    final weekendPct = weekend / monthTotal * 100;
    if (weekendPct >= 40) {
      out.add((
      Icons.weekend_rounded,
      '${weekendPct.toStringAsFixed(0)}% of your spending happens on weekends',
      ));
    }
    out.add((
    Icons.savings_rounded,
    'Cutting 10% of ${top.key} would save ${_money.format(top.value * 0.1)}',
    ));
  }

  final thisWeek = sum(all.where((e) {
    final d = today.difference(day(e)).inDays;
    return d >= 0 && d < 7;
  }));
  final lastWeek = sum(all.where((e) {
    final d = today.difference(day(e)).inDays;
    return d >= 7 && d < 14;
  }));
  if (lastWeek > 0) {
    final change = (thisWeek - lastWeek) / lastWeek * 100;
    final pct = change.abs().toStringAsFixed(0);
    out.add(change >= 0
        ? (Icons.trending_up_rounded, 'Spending is up $pct% vs last week')
        : (Icons.trending_down_rounded,
    'Nice! Spending is down $pct% vs last week'));
  }
  return out;
}

class _InsightsCard extends StatelessWidget {
  final List<Entry> entries;
  final double budget;
  const _InsightsCard({required this.entries, required this.budget});

  @override
  Widget build(BuildContext context) {
    final items = _buildInsights(entries, budget);
    if (items.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: context.accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_rounded,
                  size: 20, color: context.accent),
              SizedBox(width: 8),
              Text('Smart insights', style: AppTextStyles.title),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final it in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(it.$1, size: 18, color: context.accent),
                  const SizedBox(width: 10),
                  Expanded(child: Text(it.$2, style: AppTextStyles.body)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}


// ---------------------------------------------------------------------------
// Month picker
// ---------------------------------------------------------------------------

class _MonthBar extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onChanged;
  const _MonthBar({required this.month, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isCurrent = month.year == now.year && month.month == now.month;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => onChanged(DateTime(month.year, month.month - 1)),
        ),
        SizedBox(
          width: 150,
          child: Text(
            DateFormat('MMMM yyyy').format(month),
            textAlign: TextAlign.center,
            style: AppTextStyles.title,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: isCurrent
              ? null
              : () => onChanged(DateTime(month.year, month.month + 1)),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Streak and badges
// ---------------------------------------------------------------------------

class _StreakCard extends StatelessWidget {
  final List<Entry> entries;
  final double budget;
  final double monthSpent;
  const _StreakCard({
    required this.entries,
    required this.budget,
    required this.monthSpent,
  });

  @override
  Widget build(BuildContext context) {
    final streak = streakOf(entries);
    final badges = badgeList(entries, budget, monthSpent);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.local_fire_department_rounded,
                    color: AppColors.warning),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      streak == 0
                          ? 'No streak yet'
                          : '$streak day${streak == 1 ? '' : 's'} streak',
                      style: AppTextStyles.title,
                    ),
                    Text(
                      streak == 0
                          ? 'Add an expense today to start one.'
                          : 'Keep tracking every day!',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final b in badges)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: b.$3
                        ? context.accent.withValues(alpha: 0.1)
                        : AppColors.mutedOf(context),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        b.$3 ? b.$2 : Icons.lock_outline_rounded,
                        size: 16,
                        color:
                        b.$3 ? context.accent : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        b.$1,
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w600,
                          color: b.$3
                              ? context.accent
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}


// ---------------------------------------------------------------------------
// Mood pet
// ---------------------------------------------------------------------------

class _MoodPet extends StatelessWidget {
  final double spent;
  final double budget;
  const _MoodPet({required this.spent, required this.budget});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month + 1, 0).day;

    String emoji;
    String title;
    String sub;
    Color color;

    if (budget <= 0) {
      emoji = '😊';
      title = 'Hi, I am Penny!';
      sub = 'Set a monthly budget and I will keep an eye on you.';
      color = context.accent;
    } else {
      final r = spent / budget;
      if (r <= 1 && now.day == lastDay && spent > 0) {
        emoji = '🥳';
        title = 'Party time!';
        sub = 'You finished the month within budget.';
        color = AppColors.secondary;
      } else if (r < 0.5) {
        emoji = '😄';
        title = 'Super!';
        sub = 'You are saving really well this month.';
        color = AppColors.secondary;
      } else if (r < 0.8) {
        emoji = '🙂';
        title = 'Doing fine';
        sub = 'Keep going, you are on track.';
        color = context.accent;
      } else if (r < 1) {
        emoji = '😰';
        title = 'Careful!';
        sub = 'Your budget is almost over.';
        color = AppColors.warning;
      } else {
        emoji = '😭';
        title = 'Budget exceeded';
        sub = 'Time to cut back for the rest of the month.';
        color = AppColors.expense;
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: Text(
              emoji,
              key: ValueKey(emoji),
              style: const TextStyle(fontSize: 46),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppTextStyles.title.copyWith(color: color)),
                const SizedBox(height: 2),
                Text(sub, style: AppTextStyles.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


// ---------------------------------------------------------------------------
// Quick add
// ---------------------------------------------------------------------------

class _QuickAddBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSubmit;
  const _QuickAddBar({required this.controller, required this.onSubmit});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmit(),
          decoration: InputDecoration(
            hintText: 'Quick add: lunch 120',
            prefixIcon:
            const Icon(Icons.bolt_rounded, color: AppColors.warning),
            suffixIcon: IconButton.filled(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.send_rounded, size: 18),
              onPressed: onSubmit,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 6, left: 4),
          child: Text(
            'Try: "bus 40 yesterday", "client lunch 500", "rent 8,000"',
            style: AppTextStyles.caption,
          ),
        ),
      ],
    );
  }
}


// ---------------------------------------------------------------------------
// Appearance sheet (theme mode + accent colour)
// ---------------------------------------------------------------------------

void showThemeSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => Consumer<ThemeProvider>(
      builder: (ctx, t, child) => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Appearance', style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.md),
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text('System'),
                  icon: Icon(Icons.brightness_auto_rounded),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Light'),
                  icon: Icon(Icons.light_mode_rounded),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text('Dark'),
                  icon: Icon(Icons.dark_mode_rounded),
                ),
              ],
              selected: {t.mode},
              onSelectionChanged: (s) => t.setMode(s.first),
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('Accent color', style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [
                for (var i = 0; i < ThemeProvider.accents.length; i++)
                  GestureDetector(
                    onTap: () => t.setAccent(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: ThemeProvider.accents[i].$2,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: t.accentIndex == i
                              ? Theme.of(ctx).colorScheme.onSurface
                              : Colors.transparent,
                          width: 3,
                        ),
                      ),
                      child: t.accentIndex == i
                          ? const Icon(Icons.check_rounded,
                          color: Colors.white)
                          : null,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}