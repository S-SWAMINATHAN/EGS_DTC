import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_categories.dart';
import '../core/app_colors.dart';
import '../core/app_spacing.dart';
import '../core/app_text_styles.dart';
import '../core/responsive.dart';
import '../models/entry.dart';
import '../providers/auth_provider.dart';
import '../providers/entry_provider.dart';
import 'category_summary_screen.dart';
import 'entry_form_screen.dart';

final _money = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹ ',
  decimalDigits: 2,
);
final _dateFmt = DateFormat('dd MMM yyyy');

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser ?? '';

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('SpendWise'),
          actions: [
            IconButton(
              icon: const Icon(Icons.pie_chart_rounded),
              tooltip: 'Category Summary',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CategorySummaryScreen(),
                ),
              ),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.account_circle_rounded),
              onSelected: (v) {
                if (v == 'logout') context.read<AuthProvider>().logout();
              },
              itemBuilder: (_) => [
                PopupMenuItem(enabled: false, child: Text('Hi, $user')),
                const PopupMenuItem(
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
            ),
          ],
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            indicatorColor: Colors.white,
            tabs: [
              Tab(icon: Icon(Icons.home_rounded), text: 'Home'),
              Tab(icon: Icon(Icons.work_rounded), text: 'Work'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _TypeTab(type: 'Home'),
            _TypeTab(type: 'Work'),
          ],
        ),
        floatingActionButton: Builder(
          builder: (ctx) => FloatingActionButton.extended(
            icon: const Icon(Icons.add),
            label: const Text('Add'),
            onPressed: () {
              final i = DefaultTabController.of(ctx).index;
              Navigator.push(
                ctx,
                MaterialPageRoute(
                  builder: (_) =>
                      EntryFormScreen(initialType: i == 0 ? 'Home' : 'Work'),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TypeTab extends StatefulWidget {
  final String type;
  const _TypeTab({required this.type});

  @override
  State<_TypeTab> createState() => _TypeTabState();
}

class _TypeTabState extends State<_TypeTab> with AutomaticKeepAliveClientMixin {
  String _category = 'All';

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final p = context.watch<EntryProvider>();
    final all = p.byType(widget.type);
    final list = _category == 'All'
        ? all
        : all.where((e) => e.category == _category).toList();

    return ResponsiveBody(
      child: Column(
        children: [
          _SummaryHeader(
            label: 'Total ${widget.type} Expenses',
            total: _money.format(p.totalOf(widget.type)),
            count: all.length,
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: _category,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Filter by category',
              prefixIcon: Icon(Icons.filter_list_rounded),
            ),
            items: [
              const DropdownMenuItem(
                value: 'All',
                child: Text('All categories'),
              ),
              ...AppCategories.list.map(
                (c) => DropdownMenuItem(
                  value: c,
                  child: Row(
                    children: [
                      Icon(
                        AppCategories.icon(c),
                        size: 18,
                        color: AppColors.forCategory(c),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(c),
                    ],
                  ),
                ),
              ),
            ],
            onChanged: (v) => setState(() => _category = v ?? 'All'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: list.isEmpty
                ? _EmptyState(type: widget.type, filtered: _category != 'All')
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: list.length,
                    itemBuilder: (context, i) => _EntryCard(entry: list[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  final Entry entry;
  const _EntryCard({required this.entry});

  void _edit(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EntryFormScreen(entry: entry)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forCategory(entry.category);
    final radius = BorderRadius.circular(AppSpacing.radius);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Dismissible(
        key: ValueKey(entry.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.expense,
            borderRadius: radius,
          ),
          child: const Icon(Icons.delete_rounded, color: Colors.white),
        ),
        onDismissed: (_) {
          context.read<EntryProvider>().remove(entry.id!);
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text('"${entry.title}" deleted')));
        },
        child: Card(
          margin: EdgeInsets.zero,
          child: InkWell(
            borderRadius: radius,
            onTap: () => _edit(context),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(
                      AppCategories.icon(entry.category),
                      color: color,
                    ),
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
                          style: AppTextStyles.title.copyWith(fontSize: 16),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${entry.category} • ${_dateFmt.format(entry.date)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 90),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        _money.format(entry.amount),
                        style: AppTextStyles.title.copyWith(
                          fontSize: 15,
                          color: AppColors.expense,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_rounded),
                    tooltip: 'Edit',
                    color: AppColors.primary,
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _edit(context),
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

class _SummaryHeader extends StatelessWidget {
  final String label;
  final String total;
  final int count;
  const _SummaryHeader({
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
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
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
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count ${count == 1 ? 'entry' : 'entries'}',
              style: AppTextStyles.caption.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String type;
  final bool filtered;
  const _EmptyState({required this.type, required this.filtered});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              type == 'Work' ? Icons.work_outline_rounded : Icons.home_outlined,
              size: 64,
              color: AppColors.textSecondary.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              filtered ? 'No matching entries' : 'No $type expenses yet',
              style: AppTextStyles.title,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              filtered
                  ? 'Try a different category filter.'
                  : 'Tap + Add to create your first entry.',
              textAlign: TextAlign.center,
              style: AppTextStyles.subtitle,
            ),
          ],
        ),
      ),
    );
  }
}
