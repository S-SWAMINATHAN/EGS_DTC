import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_categories.dart';
import '../core/app_colors.dart';
import '../core/app_spacing.dart';
import '../core/app_text_styles.dart';
import '../core/responsive.dart';
import '../providers/entry_provider.dart';

final _money = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹ ',
  decimalDigits: 2,
);

class CategorySummaryScreen extends StatefulWidget {
  const CategorySummaryScreen({super.key});

  @override
  State<CategorySummaryScreen> createState() => _CategorySummaryScreenState();
}

class _CategorySummaryScreenState extends State<CategorySummaryScreen> {
  String _view = 'All';
  int _touched = -1;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<EntryProvider>();
    final type = _view == 'All' ? null : _view;
    final list = type == null ? p.entries : p.byType(type);
    final totals = p.categoryTotalsOf(type);
    final grand = p.totalOf(type);
    final keys = totals.keys.toList()
      ..sort((a, b) => totals[b]!.compareTo(totals[a]!));

    final counts = <String, int>{};
    for (final e in list) {
      counts[e.category] = (counts[e.category] ?? 0) + 1;
    }
    final avg = list.isEmpty ? 0.0 : grand / list.length;
    final highest = list.fold(0.0, (a, e) => e.amount > a ? e.amount : a);

    Widget body;
    if (p.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (p.error != null) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 56,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(p.error!, style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: () => p.load(),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
    } else {
      body = ListView(
        children: [
          SegmentedButton<String>(
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: 'All', label: Text('All')),
              ButtonSegment(
                value: 'Home',
                label: Text('Home'),
                icon: Icon(Icons.home_rounded),
              ),
              ButtonSegment(
                value: 'Work',
                label: Text('Work'),
                icon: Icon(Icons.work_rounded),
              ),
            ],
            selected: {_view},
            onSelectionChanged: (s) => setState(() {
              _view = s.first;
              _touched = -1;
            }),
          ),
          const SizedBox(height: AppSpacing.md),
          if (keys.isEmpty)
            const _EmptyState()
          else ...[
            _Hero(
              keys: keys,
              totals: totals,
              grand: grand,
              touched: _touched,
              onTouch: (i) {
                if (i != _touched) setState(() => _touched = i);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _Personality(
              category: keys.first,
              pct: grand == 0 ? 0 : totals[keys.first]! / grand * 100,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    icon: Icons.receipt_long_rounded,
                    label: 'Entries',
                    value: '${list.length}',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _Stat(
                    icon: Icons.functions_rounded,
                    label: 'Average',
                    value: _money.format(avg),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _Stat(
                    icon: Icons.trending_up_rounded,
                    label: 'Highest',
                    value: _money.format(highest),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const Text('Ranking', style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.sm),
            for (var i = 0; i < keys.length; i++)
              _RankCard(
                rank: i + 1,
                name: keys[i],
                amount: totals[keys[i]]!,
                count: counts[keys[i]] ?? 0,
                ratio: grand == 0 ? 0.0 : totals[keys[i]]! / grand,
              ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Category Insights')),
      body: ResponsiveBody(child: body),
    );
  }
}

class _Hero extends StatelessWidget {
  final List<String> keys;
  final Map<String, double> totals;
  final double grand;
  final int touched;
  final ValueChanged<int> onTouch;
  const _Hero({
    required this.keys,
    required this.totals,
    required this.grand,
    required this.touched,
    required this.onTouch,
  });

  @override
  Widget build(BuildContext context) {
    final hasTouch = touched >= 0 && touched < keys.length;
    final top = keys.first;
    final topPct = grand == 0 ? 0 : (totals[top]! / grand * 100);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 210,
            height: 210,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 3,
                    centerSpaceRadius: 70,
                    centerSpaceColor: AppColors.surfaceOf(context),
                    pieTouchData: PieTouchData(
                      touchCallback: (event, resp) {
                        final i =
                            (!event.isInterestedForInteractions ||
                                resp == null ||
                                resp.touchedSection == null)
                            ? -1
                            : resp.touchedSection!.touchedSectionIndex;
                        onTouch(i);
                      },
                    ),
                    sections: [
                      for (var i = 0; i < keys.length; i++)
                        PieChartSectionData(
                          value: totals[keys[i]]!,
                          color: AppColors.chartColors(
                            Theme.of(context).colorScheme,
                          )[i % 6],
                          radius: i == touched ? 34 : 26,
                          showTitle: false,
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 50),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        hasTouch ? keys[touched] : 'Total',
                        style: AppTextStyles.captionOf(context),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _money.format(
                            hasTouch ? totals[keys[touched]]! : grand,
                          ),
                          style: AppTextStyles.title.copyWith(fontSize: 20),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: context.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppCategories.icon(top), color: context.accent, size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Most spent on $top (${topPct.toStringAsFixed(0)}%)',
                    style: AppTextStyles.subtitleOf(context).copyWith(
                      color: context.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _Stat({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: context.accent),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTextStyles.title.copyWith(fontSize: 14),
            ),
          ),
          Text(label, style: AppTextStyles.captionOf(context)),
        ],
      ),
    );
  }
}

class _RankCard extends StatelessWidget {
  final int rank;
  final String name;
  final double amount;
  final int count;
  final double ratio;
  const _RankCard({
    required this.rank,
    required this.name,
    required this.amount,
    required this.count,
    required this.ratio,
  });

  @override
  Widget build(BuildContext context) {
    final color = context.accent;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(AppCategories.icon(name), color: color),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#$rank  $name',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.title.copyWith(fontSize: 15),
                    ),
                    Text(
                      '$count ${count == 1 ? 'entry' : 'entries'}',
                      style: AppTextStyles.captionOf(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _money.format(amount),
                    style: AppTextStyles.title.copyWith(
                      fontSize: 15,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: ratio),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, v, child) => Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: v,
                      minHeight: 8,
                      color: color,
                      backgroundColor: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '${(ratio * 100).toStringAsFixed(0)}%',
                  style: AppTextStyles.captionOf(context)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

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
            child: Icon(
              Icons.pie_chart_outline_rounded,
              size: 44,
              color: context.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('No data yet', style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Add an expense to see your category insights.',
            textAlign: TextAlign.center,
            style: AppTextStyles.subtitleOf(context),
          ),
        ],
      ),
    );
  }
}

class _Personality extends StatelessWidget {
  final String category;
  final double pct;
  const _Personality({required this.category, required this.pct});

  @override
  Widget build(BuildContext context) {
    const map = <String, (String, String)>{
      'Food': ('Foodie', 'Good food makes you happy.'),
      'Travel': ('Traveler', 'Your wallet loves the road.'),
      'Shopping': ('Shopaholic', 'Retail therapy is your thing.'),
      'Bills': ('Responsible Adult', 'You always pay on time.'),
      'Education': ('Scholar', 'You invest in knowledge.'),
      'Work': ('Professional', 'You invest in your career.'),
      'Meetings': ('Networker', 'Client meetings are your thing.'),
      'Commute': ('Road Warrior', 'Always on the move for work.'),
      'Supplies': ('Organizer', 'You keep the office stocked.'),
      'Equipment': ('Tech Pro', 'You invest in good tools.'),
      'Training': ('Skill Builder', 'You invest in new skills.'),
      'Other': ('Mystery Spender', 'Hard to put you in a box.'),
    };
    final it = map[category] ?? map['Other']!;
    final color = context.accent;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(AppCategories.icon(category), size: 32, color: color),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your spending personality',
                  style: AppTextStyles.captionOf(context),
                ),
                Text(
                  it.$1,
                  style: AppTextStyles.headline.copyWith(color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  '${it.$2} $category is ${pct.toStringAsFixed(0)}% of your spending.',
                  style: AppTextStyles.body,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
