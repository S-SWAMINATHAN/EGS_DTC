import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_spacing.dart';
import '../core/app_text_styles.dart';
import '../core/badges.dart';
import '../core/report_service.dart';
import '../core/responsive.dart';
import '../providers/auth_provider.dart';
import '../providers/entry_provider.dart';
import '../widgets/user_avatar.dart';
import 'dashboard_screen.dart' show showThemeSheet;

final _money = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹ ',
  decimalDigits: 0,
);

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = AppColors.isDark(context);
    final profileHeaderColor = isDark
        ? scheme.primaryContainer
        : scheme.primary;
    final profileHeaderText = isDark
        ? scheme.onPrimaryContainer
        : scheme.onPrimary;
    final user = context.watch<AuthProvider>().currentUser ?? '';
    final p = context.watch<EntryProvider>();
    final name = user.isEmpty ? '' : user[0].toUpperCase() + user.substring(1);

    final entries = p.entries;
    final streak = streakOf(entries);
    final badges = badgeList(entries, p.budget, p.monthSpent);
    final unlocked = badges.where((b) => b.$3).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ResponsiveBody(
        maxWidth: 600,
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          children: [
            // ---------- Header ----------
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: profileHeaderColor,
                borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
              ),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: () => showAvatarSheet(context),
                    child: Stack(
                      children: [
                        UserAvatar(radius: 44, name: name, light: true),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Icon(
                            Icons.edit_rounded,
                            size: 20,
                            color: context.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    name,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: profileHeaderText,
                    ),
                  ),
                  Text(
                    '@$user',
                    style: AppTextStyles.subtitleOf(context).copyWith(
                      color: profileHeaderText.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // ---------- Stats (2 equal tiles) ----------
            Row(
              children: [
                Expanded(
                  child: _ProfileStat(
                    icon: Icons.receipt_long_rounded,
                    label: 'Entries',
                    value: '${entries.length}',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _ProfileStat(
                    icon: Icons.payments_rounded,
                    label: 'Total spent',
                    value: _money.format(p.total),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            _StreakAchievementsCard(
              streak: streak,
              badges: badges,
              unlocked: unlocked,
            ),
            const SizedBox(height: AppSpacing.lg),

            // ---------- Settings ----------
            const _SectionTitle(title: 'Settings'),
            const SizedBox(height: AppSpacing.sm),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
                border: Border.all(color: AppColors.borderOf(context)),
              ),
              child: Column(
                children: [
                  _SettingTile(
                    icon: Icons.palette_rounded,
                    title: 'Appearance',
                    subtitle: 'Theme mode and accent color',
                    onTap: () => showThemeSheet(context),
                  ),
                  const Divider(height: 1, indent: 72),
                  _SettingTile(
                    icon: Icons.picture_as_pdf_rounded,
                    title: 'Monthly report (PDF)',
                    subtitle: 'Choose a month and download',
                    onTap: () => _pickReportMonth(context),
                  ),
                  const Divider(height: 1, indent: 72),
                  _SettingTile(
                    icon: Icons.lock_reset_rounded,
                    title: 'Change password',
                    onTap: () => _changePassword(context),
                  ),
                  const Divider(height: 1, indent: 72),
                  _SettingTile(
                    icon: Icons.delete_sweep_rounded,
                    title: 'Clear all expenses',
                    subtitle: 'Removes every entry of this account',
                    destructive: true,
                    onTap: () => _clearAll(context),
                  ),
                  const Divider(height: 1, indent: 72),
                  _SettingTile(
                    icon: Icons.logout_rounded,
                    title: 'Logout',
                    destructive: true,
                    onTap: () {
                      final auth = context.read<AuthProvider>();
                      Navigator.of(context).popUntil((r) => r.isFirst);
                      auth.logout();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _pickReportMonth(BuildContext context) async {
  final picked = await showDatePicker(
    context: context,
    initialDate: DateTime.now(),
    firstDate: DateTime(2020),
    lastDate: DateTime(2100),
    helpText: 'PICK ANY DAY OF THE MONTH',
  );
  if (picked == null || !context.mounted) return;
  await downloadMonthlyReport(context, DateTime(picked.year, picked.month));
}

Future<void> _clearAll(BuildContext context) async {
  final provider = context.read<EntryProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Clear all expenses?'),
      content: const Text('This cannot be undone.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(
            'Clear all',
            style: TextStyle(color: Theme.of(ctx).colorScheme.error),
          ),
        ),
      ],
    ),
  );
  if (ok == true) {
    await provider.clearAll();
    messenger.showSnackBar(
      const SnackBar(content: Text('All expenses cleared')),
    );
  }
}

Future<void> _changePassword(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final oldC = TextEditingController();
  final newC = TextEditingController();
  final confC = TextEditingController();
  String? error;

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('Change password'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    error!,
                    style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                  ),
                ),
              TextField(
                controller: oldC,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Current password',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newC,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New password (min 6)',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confC,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm new password',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
            onPressed: () async {
              if (newC.text.length < 6) {
                setState(() => error = 'Minimum 6 characters');
                return;
              }
              if (newC.text != confC.text) {
                setState(() => error = 'Passwords do not match');
                return;
              }
              final err = await auth.changePassword(oldC.text, newC.text);
              if (err != null) {
                setState(() => error = err);
                return;
              }
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Update'),
          ),
        ],
      ),
    ),
  );

  if (ok == true) {
    messenger.showSnackBar(const SnackBar(content: Text('Password updated')));
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? trailing;
  const _SectionTitle({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppTextStyles.title)),
        if (trailing != null)
          Text(trailing!, style: AppTextStyles.captionOf(context)),
      ],
    );
  }
}

class _ProfileStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _ProfileStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.md,
        horizontal: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 22, color: context.accent),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppTextStyles.title.copyWith(fontSize: 16),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.captionOf(context)),
        ],
      ),
    );
  }
}

class _StreakAchievementsCard extends StatelessWidget {
  final int streak;
  final List<(String, IconData, bool)> badges;
  final int unlocked;

  const _StreakAchievementsCard({
    required this.streak,
    required this.badges,
    required this.unlocked,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: AppColors.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(
            title: 'Streak & achievements',
            trailing: '$unlocked of ${badges.length} unlocked',
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondary
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.local_fire_department_rounded,
                  size: 24,
                  color: Theme.of(context).colorScheme.secondary,
                ),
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
                      style: AppTextStyles.captionOf(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.count(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.sm,
            mainAxisSpacing: AppSpacing.sm,
            mainAxisExtent: 60,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final badge in badges)
                _BadgeTile(label: badge.$1, icon: badge.$2, unlocked: badge.$3),
            ],
          ),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool unlocked;
  const _BadgeTile({
    required this.label,
    required this.icon,
    required this.unlocked,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      decoration: BoxDecoration(
        color: unlocked
            ? accent.withValues(alpha: 0.1)
            : AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: unlocked
              ? accent.withValues(alpha: 0.5)
              : AppColors.borderOf(context),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: unlocked ? 0.18 : 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              unlocked ? icon : Icons.lock_outline_rounded,
              size: 20,
              color: unlocked ? accent : AppColors.textSecondaryOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: unlocked ? null : AppColors.textSecondaryOf(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool destructive;
  final VoidCallback onTap;
  const _SettingTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final accent = context.accent;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 2,
        ),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: accent, size: 22),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: destructive ? Theme.of(context).colorScheme.error : null,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(subtitle!, style: AppTextStyles.captionOf(context)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
