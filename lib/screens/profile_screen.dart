import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/app_colors.dart';
import '../core/app_spacing.dart';
import '../core/app_text_styles.dart';
import '../core/badges.dart';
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
    final user = context.watch<AuthProvider>().currentUser ?? '';
    final p = context.watch<EntryProvider>();
    final name = user.isEmpty ? '' : user[0].toUpperCase() + user.substring(1);

    final entries = p.entries;
    final days = entries
        .map((e) => DateTime(e.date.year, e.date.month, e.date.day))
        .toSet()
        .length;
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
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: AppColors.heroOf(context),
                borderRadius: BorderRadius.circular(24),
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
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: Colors.white,
                            child: Icon(Icons.edit_rounded,
                                size: 16, color: context.accent),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    '@$user',
                    style: AppTextStyles.subtitle
                        .copyWith(color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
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
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _ProfileStat(
                    icon: Icons.local_fire_department_rounded,
                    label: '$days active days',
                    value: '$streak day streak',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                const Expanded(
                  child: Text('Badges', style: AppTextStyles.title),
                ),
                Text('$unlocked of ${badges.length} unlocked',
                    style: AppTextStyles.caption),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final b in badges)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: b.$3
                          ? context.accent.withValues(alpha: 0.12)
                          : AppColors.mutedOf(context),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          b.$3 ? b.$2 : Icons.lock_outline_rounded,
                          size: 16,
                          color: b.$3
                              ? context.accent
                              : AppColors.textSecondary,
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
            const SizedBox(height: AppSpacing.lg),
            const Text('Settings', style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.sm),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceOf(context),
                borderRadius: BorderRadius.circular(20),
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
                  const Divider(height: 1),
                  _SettingTile(
                    icon: Icons.lock_reset_rounded,
                    title: 'Change password',
                    onTap: () => _changePassword(context),
                  ),
                  const Divider(height: 1),
                  _SettingTile(
                    icon: Icons.delete_sweep_rounded,
                    title: 'Clear all expenses',
                    subtitle: 'Removes every entry of this account',
                    color: AppColors.expense,
                    onTap: () => _clearAll(context),
                  ),
                  const Divider(height: 1),
                  _SettingTile(
                    icon: Icons.logout_rounded,
                    title: 'Logout',
                    color: AppColors.expense,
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
          child: const Text('Clear all',
              style: TextStyle(color: AppColors.expense)),
        ),
      ],
    ),
  );
  if (ok == true) {
    await provider.clearAll();
    messenger.showSnackBar(const SnackBar(content: Text('All expenses cleared')));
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
                  child: Text(error!,
                      style: const TextStyle(color: AppColors.expense)),
                ),
              TextField(
                controller: oldC,
                obscureText: true,
                decoration:
                const InputDecoration(labelText: 'Current password'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: newC,
                obscureText: true,
                decoration: const InputDecoration(
                    labelText: 'New password (min 6)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confC,
                obscureText: true,
                decoration:
                const InputDecoration(labelText: 'Confirm new password'),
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
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(18),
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
            child: Text(value,
                style: AppTextStyles.title.copyWith(fontSize: 14)),
          ),
          Text(label, style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? color;
  final VoidCallback onTap;
  const _SettingTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.accent;
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: c.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: c, size: 22),
      ),
      title: Text(title,
          style: TextStyle(
              fontWeight: FontWeight.w600, color: color)),
      subtitle: subtitle == null
          ? null
          : Text(subtitle!, style: AppTextStyles.caption),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}