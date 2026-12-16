import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'coin_store.dart';

const _rewardGreen = Color(0xFF16A085);
const _rewardInk = Color(0xFF102C35);

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  String _category = 'All';
  bool _busy = false;

  Future<void> _redeem(RewardCoupon coupon) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Redeem sample coupon?'),
        content: Text(
          '${coupon.coins} coins will be deducted. This is a sample coupon '
          'for testing and is not an offer from a real provider.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Redeem'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await CoinStore.instance.redeem(coupon);
      if (mounted) _message('Sample coupon redeemed');
    } catch (e) {
      if (mounted) _message('Could not redeem coupon: $e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(Map<String, Object?> redemption) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel this redemption?'),
        content: const Text(
          'The sample coupon will be marked cancelled and its coins refunded.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep coupon'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel redemption'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await CoinStore.instance.cancelRedemption(redemption['id'] as int);
      if (mounted) _message('Redemption cancelled and coins refunded');
    } catch (e) {
      if (mounted) _message('Could not cancel redemption: $e', error: true);
    }
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) _message('Coupon code copied');
  }

  void _message(String value, {bool error = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(value),
          behavior: SnackBarBehavior.floating,
          backgroundColor: error ? Colors.red.shade700 : _rewardInk,
        ),
      );
  }

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: CoinStore.instance,
    builder: (context, _) {
      final store = CoinStore.instance;
      final ink = Theme.of(context).colorScheme.onSurface;
      final categories = [
        'All',
        ...RewardCoupon.catalogue.map((coupon) => coupon.category).toSet(),
      ];
      final coupons = RewardCoupon.catalogue.where(
        (coupon) => _category == 'All' || coupon.category == _category,
      );
      return RefreshIndicator(
        onRefresh: store.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 32),
          children: [
            Text(
              'Rewards',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: ink,
              ),
            ),
            const Text(
              'Earn coins for new transactions and redeem sample coupons.',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1C9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.monetization_on,
                    color: Color(0xFFB77900),
                    size: 38,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${store.balance} coins',
                          style: const TextStyle(
                            fontSize: 24,
                            color: _rewardInk,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'Available balance',
                          style: TextStyle(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh rewards',
                    onPressed: store.load,
                    icon: const Icon(Icons.refresh, color: _rewardInk),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _totalCard('Total earned', store.totalEarned)),
                const SizedBox(width: 9),
                Expanded(child: _totalCard('Redeemed', store.totalRedeemed)),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Available sample coupons',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: categories
                    .map(
                      (category) => Padding(
                        padding: const EdgeInsets.only(right: 7),
                        child: ChoiceChip(
                          label: Text(category),
                          selected: _category == category,
                          onSelected: (_) =>
                              setState(() => _category = category),
                          selectedColor: _rewardGreen.withValues(alpha: .18),
                          labelStyle: TextStyle(
                            color: _category == category ? _rewardGreen : ink,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 8),
            _card(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: _rewardGreen, size: 19),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Sample catalogue only — these codes are for demonstrating '
                      'the offline rewards flow and are not live partner offers.',
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            if (coupons.isEmpty)
              const _EmptyRewards(
                icon: Icons.local_activity_outlined,
                message: 'No sample coupons in this category.',
              )
            else
              ...coupons.map((coupon) {
                final valid = coupon.isValid;
                final eligible = store.balance >= coupon.coins;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: _rewardGreen.withValues(
                                alpha: .12,
                              ),
                              child: Icon(
                                _categoryIcon(coupon.category),
                                color: _rewardGreen,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    coupon.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: ink,
                                    ),
                                  ),
                                  Text(
                                    '${coupon.category} • ${coupon.coins} coins',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        Text(
                          coupon.description,
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          valid
                              ? 'Sample validity through ${DateFormat('dd MMM yyyy').format(coupon.validUntil.subtract(const Duration(days: 1)))}'
                              : 'Expired sample coupon',
                          style: TextStyle(
                            color: valid ? _rewardGreen : Colors.red,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _busy || !valid || !eligible
                                ? null
                                : () => _redeem(coupon),
                            style: FilledButton.styleFrom(
                              backgroundColor: _rewardGreen,
                            ),
                            child: Text(
                              !valid
                                  ? 'Unavailable'
                                  : eligible
                                  ? 'Redeem for ${coupon.coins} coins'
                                  : 'Need ${coupon.coins - store.balance} more coins',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 12),
            Text(
              'Redeemed coupons',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            if (store.redemptions.isEmpty)
              const _EmptyRewards(
                icon: Icons.confirmation_number_outlined,
                message: 'Your redeemed coupons will appear here.',
              )
            else
              ...store.redemptions.map((redemption) {
                final redeemed = redemption['status'] == 'redeemed';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${redemption['coupon_name']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              redeemed ? 'Redeemed' : 'Cancelled',
                              style: TextStyle(
                                fontSize: 11,
                                color: redeemed ? _rewardGreen : Colors.grey,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${redemption['coins']} coins • ${DateFormat('dd MMM yyyy').format(DateTime.parse('${redemption['created_at']}'))}',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 11,
                          ),
                        ),
                        if (redeemed)
                          Wrap(
                            spacing: 4,
                            children: [
                              TextButton.icon(
                                onPressed: () =>
                                    _copyCode('${redemption['coupon_code']}'),
                                icon: const Icon(Icons.copy, size: 16),
                                label: const Text('Copy sample code'),
                              ),
                              TextButton(
                                onPressed: () => _cancel(redemption),
                                child: const Text('Cancel and refund'),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 12),
            Text(
              'Reward history',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: ink,
              ),
            ),
            const SizedBox(height: 8),
            if (store.history.isEmpty)
              const _EmptyRewards(
                icon: Icons.history,
                message: 'New transaction rewards will appear here.',
              )
            else
              _card(
                child: Column(
                  children: store.history.map((item) {
                    final coins = (item['coins'] as num).toInt();
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(
                        coins < 0 ? Icons.redeem : Icons.monetization_on,
                        color: coins < 0 ? Colors.orange : _rewardGreen,
                      ),
                      title: Text('${item['reason']}'),
                      subtitle: Text(
                        DateFormat('dd MMM yyyy, HH:mm')
                            .format(DateTime.parse('${item['created_at']}')),
                      ),
                      trailing: Text(
                        '${coins > 0 ? '+' : ''}$coins',
                        style: TextStyle(
                          color: coins < 0 ? Colors.orange : _rewardGreen,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _totalCard(String label, int amount) => _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        const SizedBox(height: 3),
        Text(
          '$amount',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ),
  );

  IconData _categoryIcon(String category) => switch (category) {
    'Shopping' => Icons.shopping_bag_outlined,
    'Food' => Icons.restaurant_outlined,
    'Entertainment' => Icons.movie_outlined,
    'Lifestyle' => Icons.favorite_border,
    _ => Icons.language,
  };
}

class _EmptyRewards extends StatelessWidget {
  const _EmptyRewards({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 14),
    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        Icon(icon, size: 28, color: Colors.grey),
        const SizedBox(height: 7),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
      ],
    ),
  );
}
