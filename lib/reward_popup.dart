import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

const _gold = Color(0xFFFFC83D);
const _goldDark = Color(0xFFE59A00);
const _goldText = Color(0xFFB77900);
const _ink = Color(0xFF102C35);
const _accent = Color(0xFF16A085);

/// A shiny gold coin used in the popup, app bar chip and dashboard card.
class CoinIcon extends StatelessWidget {
  final double size;
  const CoinIcon({super.key, this.size = 24});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const LinearGradient(
        colors: [Color(0xFFFFE27A), _gold, _goldDark],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      border: Border.all(color: const Color(0xFFFFF1B8), width: size * .06),
      boxShadow: [
        BoxShadow(
          color: _goldDark.withValues(alpha: .35),
          blurRadius: size * .25,
          offset: Offset(0, size * .08),
        ),
      ],
    ),
    child: Center(
      child: Icon(
        Icons.currency_rupee_rounded,
        size: size * .56,
        color: const Color(0xFF9A5B00),
      ),
    ),
  );
}

/// Shows the animated "Transaction Saved Successfully!" coin reward.
/// Call this only AFTER the database save (and coin award) has succeeded.
Future<void> showCoinReward(
  BuildContext context, {
  required int earned,
  required int balance,
}) {
  HapticFeedback.mediumImpact();
  SystemSound.play(SystemSoundType.click);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss reward',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (_, _, _) =>
        CoinRewardDialog(earned: earned, balance: balance),
    transitionBuilder: (_, anim, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
      child: child,
    ),
  );
}

class _Flyer {
  final double angle, speed, size, delay, spins;
  const _Flyer(this.angle, this.speed, this.size, this.delay, this.spins);
}

class CoinRewardDialog extends StatefulWidget {
  final int earned, balance;
  const CoinRewardDialog({
    super.key,
    required this.earned,
    required this.balance,
  });

  @override
  State<CoinRewardDialog> createState() => _CoinRewardDialogState();
}

class _CoinRewardDialogState extends State<CoinRewardDialog>
    with SingleTickerProviderStateMixin {
  static const double _originY = 24 + 43; // centre of the big coin
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final List<_Flyer> _flyers;
  Timer? _autoClose;

  @override
  void initState() {
    super.initState();
    final r = math.Random(42);
    _flyers = List.generate(
      16,
      (i) => _Flyer(
        -math.pi + (i + .5) / 16 * math.pi + (r.nextDouble() - .5) * .25,
        130 + r.nextDouble() * 110,
        14 + r.nextDouble() * 12,
        r.nextDouble() * .22,
        1 + r.nextInt(3).toDouble(),
      ),
    );
    _burst.forward();
    _autoClose = Timer(const Duration(milliseconds: 3600), () {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _autoClose?.cancel();
    _burst.dispose();
    super.dispose();
  }

  Widget _flyer(_Flyer f, double v, double centerX) {
    final t = ((v - f.delay) / (1 - f.delay)).clamp(0.0, 1.0).toDouble();
    final dx = math.cos(f.angle) * f.speed * t;
    final dy = math.sin(f.angle) * f.speed * t + 240 * t * t;
    final opacity = t < .72 ? 1.0 : ((1 - t) / .28).clamp(0.0, 1.0);
    final scale = math.min(1.0, t * 6);
    return Positioned(
      left: centerX - f.size / 2 + dx,
      top: _originY - f.size / 2 + dy,
      child: Opacity(
        opacity: opacity.toDouble(),
        child: Transform.scale(
          scale: scale,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..rotateY(t * f.spins * 2 * math.pi),
            child: CoinIcon(size: f.size),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Center(
    child: Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _card(context),
              Positioned.fill(
                child: IgnorePointer(
                  child: LayoutBuilder(
                    builder: (_, c) => AnimatedBuilder(
                      animation: _burst,
                      builder: (_, _) => Stack(
                        clipBehavior: Clip.none,
                        children: [
                          for (final f in _flyers)
                            _flyer(f, _burst.value, c.maxWidth / 2),
                        ],
                      ),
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

  Widget _card(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(28),
      boxShadow: [
        BoxShadow(
          color: _accent.withValues(alpha: .25),
          blurRadius: 30,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.elasticOut,
          builder: (_, v, child) =>
              Transform.scale(scale: v.clamp(0.0, 1.3).toDouble(), child: child),
          child: const CoinIcon(size: 86),
        ),
        const SizedBox(height: 16),
        const Text(
          'Transaction Saved Successfully!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _ink,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'You earned',
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: widget.earned),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => Text(
                '+$v',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: _goldText,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              'coins',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _goldText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF6DC),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const CoinIcon(size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Coin balance',
                  style: TextStyle(fontSize: 12, color: _ink),
                ),
              ),
              TweenAnimationBuilder<int>(
                tween: IntTween(
                  begin: widget.balance - widget.earned,
                  end: widget.balance,
                ),
                duration: const Duration(milliseconds: 1300),
                curve: const Interval(.35, 1, curve: Curves.easeOut),
                builder: (_, v, _) => Text(
                  '$v',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _goldText,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 46,
          child: FilledButton(
            onPressed: () => Navigator.of(context).maybePop(),
            style: FilledButton.styleFrom(
              backgroundColor: _accent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('Awesome!'),
          ),
        ),
      ],
    ),
  );
}