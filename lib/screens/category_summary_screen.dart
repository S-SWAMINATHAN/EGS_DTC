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

  @override
  Widget build(BuildContext context) {
    final p = context.watch<EntryProvider>();
    final type = _view == 'All' ? null : _view;
    final totals = p.categoryTotalsOf(type);
    final grand = p.totalOf(type);
    final keys = totals.keys.toList()
      ..sort((a, b) => totals[b]!.compareTo(totals[a]!));

    return Scaffold(
      appBar: AppBar(title: const Text('Category Summary')),
      body: ResponsiveBody(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SegmentedButton<String>(
                expandedInsets: EdgeInsets.zero,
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
                onSelectionChanged: (s) => setState(() => _view = s.first),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
            SliverToBoxAdapter(
              child: _TotalHeader(
                label: _view == 'All' ? 'Total Spending' : '$_view Spending',
                total: _money.format(grand),
                count: keys.length,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.md)),
            if (keys.isEmpty)
              const SliverToBoxAdapter(child: _EmptyState())
            else
              SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: Responsive.gridColumns(context),
                  mainAxisSpacing: AppSpacing.sm,
                  crossAxisSpacing: AppSpacing.md,
                  mainAxisExtent: 124,
                ),
                delegate: SliverChildBuilderDelegate((context, i) {
                  final c = keys[i];
                  final v = totals[c]!;
                  final ratio = grand == 0 ? 0.0 : v / grand;
                  return _CategoryCard(
                    name: c,
                    amount: _money.format(v),
                    ratio: ratio,
                  );
                }, childCount: keys.length),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
          ],
        ),
      ),
    );
  }
}

class _TotalHeader extends StatelessWidget {
  final String label;
  final String total;
  final int count;
  const _TotalHeader({
    required this.label,
    required this.total,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyles.subtitle.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(total, style: AppTextStyles.amount),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Across $count ${count == 1 ? 'category' : 'categories'}',
            style: AppTextStyles.caption.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String name;
  final String amount;
  final double ratio;
  const _CategoryCard({
    required this.name,
    required this.amount,
    required this.ratio,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forCategory(name);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Icon(AppCategories.icon(name), size: 18, color: color),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.title,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    amount,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.title.copyWith(fontSize: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                color: color,
                backgroundColor: color.withValues(alpha: 0.12),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${(ratio * 100).toStringAsFixed(1)}% of total',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Icon(
            Icons.pie_chart_outline_rounded,
            size: 64,
            color: AppColors.textSecondary.withValues(alpha: 0.5),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text('No data yet', style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Add an entry to see your category breakdown.',
            textAlign: TextAlign.center,
            style: AppTextStyles.subtitle,
          ),
        ],
      ),
    );
  }
}
