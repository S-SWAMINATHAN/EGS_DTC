import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'sound_service.dart';

/// success = green tick (edits), income = piggy bank, expense = wallet.
enum AnimKind { success, income, expense }

const _green = Color(0xFF159B72);
const _expenseColor = Color(0xFFE95768);
const _ink = Color(0xFF102C35);

String _fmt(double v) => NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: v == v.roundToDouble() ? 0 : 2,
).format(v);

/// Maps [t] from [a]..[b] to 0..1 (clamped) through [c].
double _iv(double t, double a, double b, [Curve c = Curves.linear]) =>
    c.transform(((t - a) / (b - a)).clamp(0.0, 1.0).toDouble());

/// Shows the success feedback. Call ONLY after the database save succeeded.
Future<void> showTransactionFeedback(
  BuildContext context, {
  required AnimKind kind,
  required double amount,
  GlobalKey? startKey,
  GlobalKey? targetKey,
  Offset? startPoint,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (kind != AnimKind.success) {
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            kind == AnimKind.income ? 'Income saved' : 'Expense saved',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
  }
  final reduce = MediaQuery.disableAnimationsOf(context);
  if (reduce) return Future<void>.value();
  if (SoundService.instance.enabled) {
    HapticFeedback.lightImpact();
    SoundService.instance.play(
      kind == AnimKind.income
          ? SoundKind.coin
          : kind == AnimKind.expense
          ? SoundKind.cash
          : SoundKind.success,
    );
  }
  final overlay = Overlay.of(context, rootOverlay: true);
  Offset? point(GlobalKey? key) {
    final render = key?.currentContext?.findRenderObject();
    if (render is RenderBox && render.hasSize) {
      return render.localToGlobal(render.size.center(Offset.zero));
    }
    return null;
  }

  final done = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _QuickSaveOverlay(
      kind: kind,
      start: startPoint ?? point(startKey),
      end: point(targetKey),
      onComplete: () {
        if (entry.mounted) entry.remove();
        if (!done.isCompleted) done.complete();
      },
    ),
  );
  overlay.insert(entry);
  return done.future;
}

class _QuickSaveOverlay extends StatefulWidget {
  const _QuickSaveOverlay({
    required this.kind,
    required this.start,
    required this.end,
    required this.onComplete,
  });
  final AnimKind kind;
  final Offset? start, end;
  final VoidCallback onComplete;
  @override
  State<_QuickSaveOverlay> createState() => _QuickSaveOverlayState();
}

class _QuickSaveOverlayState extends State<_QuickSaveOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(widget.onComplete);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            final size = MediaQuery.sizeOf(context);
            final start =
                widget.start ?? Offset(size.width / 2, size.height - 70);
            final end = widget.end ?? Offset(size.width / 2, size.height * .18);
            final center = Offset.lerp(start, end, t)!;
            final fade = 1 - ((_controller.value - .9) / .1).clamp(0.0, 1.0);
            return Stack(
              children: [
                Positioned(
                  left: center.dx - 42,
                  top: center.dy - 42,
                  width: 84,
                  height: 84,
                  child: Opacity(
                    opacity: fade,
                    child: Transform.scale(
                      scale: .7 + .3 * math.sin(math.pi * t),
                      child: CustomPaint(
                        painter: widget.kind == AnimKind.income
                            ? WalletPainter(t)
                            : widget.kind == AnimKind.expense
                            ? PiggyPainter(t)
                            : TickPainter(t),
                      ),
                    ),
                  ),
                ),
                CustomPaint(
                  size: size,
                  painter: _FlightPainter(t, widget.kind, start, end),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _FlightPainter extends CustomPainter {
  const _FlightPainter(this.t, this.kind, this.start, this.end);
  final double t;
  final AnimKind kind;
  final Offset start, end;
  @override
  void paint(Canvas canvas, Size size) {
    final count = kind == AnimKind.success
        ? 0
        : kind == AnimKind.income
        ? 5
        : 4;
    for (var i = 0; i < count; i++) {
      final local = ((t - i * .075) / .72).clamp(0.0, 1.0);
      if (local >= 1) continue;
      final p = Curves.easeOutCubic.transform(local);
      final dx =
          start.dx +
          (end.dx - start.dx) * p +
          math.sin(p * math.pi) * (i.isEven ? 42 : -42);
      final dy =
          start.dy + (end.dy - start.dy) * p - math.sin(p * math.pi) * 55;
      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate((i - 2) * p * .18);
      canvas.scale(1 - .25 * p);
      if (kind == AnimKind.expense) {
        canvas.drawCircle(
          Offset.zero,
          8,
          Paint()..color = const Color(0xFFE9B96E),
        );
        canvas.drawCircle(
          Offset.zero,
          5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = const Color(0xFF9A6A20),
        );
      } else {
        final rect = Rect.fromCenter(
          center: Offset.zero,
          width: 26,
          height: 15,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(3)),
          Paint()..color = const Color(0xFF16A085).withValues(alpha: 1 - p),
        );
        final tp = TextPainter(
          text: const TextSpan(
            text: '₹',
            style: TextStyle(color: Colors.white, fontSize: 9),
          ),
          textDirection: ui.TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _FlightPainter old) => old.t != t;
}

class FeedbackDialog extends StatefulWidget {
  final AnimKind kind;
  final double amount;
  const FeedbackDialog({super.key, required this.kind, required this.amount});
  @override
  State<FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends State<FeedbackDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  Timer? _close, _chime;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce) {
      _c.value = 1;
    } else {
      _c.forward();
    }
    _playSounds();
    _close = Timer(const Duration(seconds: 2), () {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  void _playSounds() {
    final s = SoundService.instance;
    switch (widget.kind) {
      case AnimKind.income:
        s.play(SoundKind.coin);
        _chime = Timer(
          const Duration(milliseconds: 1500),
          () => s.play(SoundKind.success),
        );
      case AnimKind.expense:
        s.play(SoundKind.cash);
        _chime = Timer(
          const Duration(milliseconds: 1100),
          () => s.play(SoundKind.success),
        );
      case AnimKind.success:
        s.play(SoundKind.success);
    }
  }

  @override
  void dispose() {
    _close?.cancel();
    _chime?.cancel();
    _c.dispose();
    super.dispose();
  }

  CustomPainter _painter(double t) {
    switch (widget.kind) {
      case AnimKind.income:
        return PiggyPainter(t);
      case AnimKind.expense:
        return WalletPainter(t);
      case AnimKind.success:
        return TickPainter(t);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final sceneH = math.min(190.0, size.height * .27);
    final kind = widget.kind;
    final accent = kind == AnimKind.expense ? _expenseColor : _green;
    final sign = kind == AnimKind.income
        ? '+'
        : kind == AnimKind.expense
        ? '-'
        : '';
    final heading = switch (kind) {
      AnimKind.income => 'Income Added!',
      AnimKind.expense => 'Expense Recorded!',
      AnimKind.success => 'Transaction Saved Successfully!',
    };
    return Center(
      child: Material(
        color: Colors.transparent,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 340,
            maxHeight: size.height * .92,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: .25),
                    blurRadius: 30,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final t = _c.value;
                    final textIn = _iv(t, .15, .4, Curves.easeOut);
                    final amountV =
                        widget.amount * _iv(t, .1, .5, Curves.easeOutCubic);
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: sceneH,
                          height: sceneH,
                          child: CustomPaint(painter: _painter(t)),
                        ),
                        const SizedBox(height: 6),
                        Opacity(
                          opacity: textIn,
                          child: Transform.translate(
                            offset: Offset(0, (1 - textIn) * 10),
                            child: Column(
                              children: [
                                Text(
                                  heading,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: _ink,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '$sign${_fmt(amountV)}',
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w800,
                                      color: accent,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CustomPaint(
                                        painter: MiniTickPainter(
                                          _iv(t, .55, .85, Curves.easeOut),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 7),
                                    Flexible(
                                      child: Text(
                                        kind == AnimKind.success
                                            ? 'Your dashboard is updated'
                                            : 'Transaction Saved Successfully!',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: FilledButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF16A085),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Done'),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ painters

void _sparkles(
  Canvas canvas,
  double t,
  List<Offset> pts,
  double firstStart,
  Color color, {
  double maxR = 8,
}) {
  final paint = Paint()..color = color;
  for (var i = 0; i < pts.length; i++) {
    final local = ((t - (firstStart + i * .07)) / .3).clamp(0.0, 1.0);
    final r = maxR * math.sin(math.pi * local);
    if (r <= .2) continue;
    final c = pts[i];
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, paint);
  }
}

/// Big green tick with bounce, ring pulse and sparkles. Logical size 220x220.
class TickPainter extends CustomPainter {
  final double t;
  TickPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 220, size.height / 220);
    const c = Offset(110, 110);
    final pop = _iv(t, 0, .42, Curves.elasticOut);
    final ring = _iv(t, .2, .7, Curves.easeOut);
    if (ring > 0 && ring < 1) {
      canvas.drawCircle(
        c,
        62 + ring * 34,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4 * (1 - ring) + .5
          ..color = _green.withValues(alpha: .35 * (1 - ring)),
      );
    }
    canvas.drawCircle(
      c,
      math.max(0.0, 62 * pop),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF3DDBA0), Color(0xFF159B72)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(Rect.fromCircle(center: c, radius: 62)),
    );
    final p = _iv(t, .28, .58, Curves.easeOut);
    if (p > 0) {
      final path = Path()
        ..moveTo(82, 112)
        ..lineTo(102, 132)
        ..lineTo(140, 90);
      final m = path.computeMetrics().first;
      canvas.drawPath(
        m.extractPath(0, m.length * p),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white,
      );
    }
    _sparkles(
      canvas,
      t,
      const [
        Offset(36, 56),
        Offset(184, 48),
        Offset(194, 148),
        Offset(30, 156),
        Offset(110, 14),
      ],
      .4,
      const Color(0xFFFFC83D),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(TickPainter old) => old.t != t;
}

class MiniTickPainter extends CustomPainter {
  final double p;
  MiniTickPainter(this.p);
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.drawCircle(Offset(s / 2, s / 2), s / 2 * p, Paint()..color = _green);
    if (p < .5) return;
    final path = Path()
      ..moveTo(s * .28, s * .52)
      ..lineTo(s * .44, s * .67)
      ..lineTo(s * .73, s * .35);
    final m = path.computeMetrics().first;
    canvas.drawPath(
      m.extractPath(0, m.length * ((p - .5) * 2).clamp(0.0, 1.0)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .11
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(MiniTickPainter old) => old.p != p;
}

/// Cute piggy bank; golden coins bounce on its back then drop into the slot.
class PiggyPainter extends CustomPainter {
  final double t;
  PiggyPainter(this.t);

  static const _pink = Color(0xFFFFA8C5);
  static const _pinkDark = Color(0xFFF783AC);
  static const _coinCount = 5;
  static const _slotX = 100.0;
  static const _coinR = 12.0;

  void _coin(Canvas canvas, Offset pos, double spin, double alpha) {
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.scale(math.max(.25, math.cos(spin).abs()), 1);
    final rect = Rect.fromCircle(center: Offset.zero, radius: _coinR);
    canvas.drawCircle(
      Offset.zero,
      _coinR,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFFFE27A), Color(0xFFFFC83D), Color(0xFFE59A00)],
          stops: [0, .6, 1],
        ).createShader(rect)
        ..color = Colors.white.withValues(alpha: alpha),
    );
    canvas.drawCircle(
      Offset.zero,
      _coinR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFB77900).withValues(alpha: alpha),
    );
    canvas.drawCircle(
      Offset.zero,
      _coinR - 4.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFFFF1B8).withValues(alpha: alpha),
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 220, size.height / 220);

    // ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(110, 208), width: 130, height: 12),
      Paint()..color = Colors.black.withValues(alpha: .10),
    );

    // coins (drawn first so the pig body hides them once they drop in)
    const hitY = 98.0 - _coinR;
    var pulse = 0.0;
    for (var i = 0; i < _coinCount; i++) {
      final u = (t - i * .1) / .5;
      if (u <= 0) continue;
      if (u >= 1) continue;
      final dx = (i.isEven ? 1 : -1) * (10.0 + i * 3);
      double x, y;
      if (u < .5) {
        final p = u / .5;
        y = 8 + (hitY - 8) * p * p;
        x = _slotX + dx * (1 - p);
      } else if (u < .75) {
        final p = (u - .5) / .25;
        y = hitY - 20 * math.sin(math.pi * p);
        x = _slotX;
      } else {
        final p = (u - .75) / .25;
        y = hitY + p * p * 46;
        x = _slotX;
        pulse += math.sin(math.pi * p);
      }
      _coin(canvas, Offset(x, y), u * math.pi * 3, (u / .08).clamp(0.0, 1.0));
    }
    pulse = pulse.clamp(0.0, 1.0);

    // pig (squashes slightly when a coin drops in)
    canvas.save();
    canvas.translate(110, 150);
    canvas.scale(1 + .03 * pulse, 1 - .035 * pulse);
    canvas.translate(-110, -150);

    final darkPaint = Paint()..color = _pinkDark;

    // tail
    canvas.drawPath(
      Path()
        ..moveTo(44, 148)
        ..cubicTo(26, 146, 26, 128, 40, 130)
        ..cubicTo(48, 131, 46, 140, 38, 138),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = _pinkDark,
    );
    // legs
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(66, 176, 26, 28),
        const Radius.circular(9),
      ),
      darkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(128, 176, 26, 28),
        const Radius.circular(9),
      ),
      darkPaint,
    );
    // body
    final body = Rect.fromCenter(
      center: const Offset(110, 150),
      width: 150,
      height: 104,
    );
    canvas.drawOval(
      body,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFC2D6), _pink, Color(0xFFFB92B5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(body),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(88, 124), width: 50, height: 16),
      Paint()..color = Colors.white.withValues(alpha: .3),
    );
    // ear
    canvas.drawPath(
      Path()
        ..moveTo(132, 108)
        ..quadraticBezierTo(142, 80, 160, 90)
        ..quadraticBezierTo(166, 104, 156, 116)
        ..close(),
      darkPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(139, 106)
        ..quadraticBezierTo(146, 90, 155, 95)
        ..quadraticBezierTo(158, 103, 152, 110)
        ..close(),
      Paint()..color = const Color(0xFFFFC2D6),
    );
    // snout
    final snout = Rect.fromCenter(
      center: const Offset(184, 152),
      width: 30,
      height: 28,
    );
    canvas.drawOval(snout, Paint()..color = const Color(0xFFFF8FB6));
    canvas.drawOval(
      snout,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = _pinkDark,
    );
    final nostril = Paint()..color = const Color(0xFFC4457A);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(179, 152), width: 5, height: 9),
      nostril,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(190, 152), width: 5, height: 9),
      nostril,
    );
    // cheek + eye
    canvas.drawCircle(
      const Offset(157, 153),
      8,
      Paint()..color = const Color(0xFFFF6F9F).withValues(alpha: .45),
    );
    canvas.drawCircle(
      const Offset(160, 134),
      5.5,
      Paint()..color = const Color(0xFF3A1F3D),
    );
    canvas.drawCircle(
      const Offset(162, 132),
      1.8,
      Paint()..color = Colors.white,
    );
    // coin slot
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: const Offset(_slotX, 101),
          width: 36,
          height: 7,
        ),
        const Radius.circular(3.5),
      ),
      Paint()..color = const Color(0xFF8A2D57),
    );
    canvas.restore();

    _sparkles(
      canvas,
      t,
      const [
        Offset(48, 70),
        Offset(168, 52),
        Offset(196, 100),
        Offset(30, 130),
      ],
      .5,
      const Color(0xFFFFD54F),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(PiggyPainter old) => old.t != t;
}

/// Stylish wallet; currency notes float out and fade away.
class WalletPainter extends CustomPainter {
  final double t;
  WalletPainter(this.t);

  static const _dirs = [-62.0, -20.0, 22.0, 64.0];
  static const _rots = [-.5, -.18, .2, .5];

  void _note(Canvas canvas, double x, double y, double rot, double alpha) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(rot);
    final r = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: 64, height: 36),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF7FE0B0), Color(0xFF2FB37F)],
        ).createShader(r.outerRect)
        ..color = Colors.white.withValues(alpha: alpha),
    );
    canvas.drawRRect(
      r.deflate(3),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: .6 * alpha),
    );
    canvas.drawCircle(
      Offset.zero,
      9,
      Paint()..color = Colors.white.withValues(alpha: .35 * alpha),
    );
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 220, size.height / 220);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(110, 205), width: 150, height: 12),
      Paint()..color = Colors.black.withValues(alpha: .10),
    );

    final bob = t < .85 ? 3 * math.sin(t * 2 * math.pi * 1.5) : 0.0;
    canvas.save();
    canvas.translate(0, bob);

    // back panel
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(28, 100, 164, 92),
        const Radius.circular(18),
      ),
      Paint()..color = const Color(0xFF3E2399),
    );

    // notes
    for (var i = 0; i < _dirs.length; i++) {
      final u = (t - (.05 + i * .11)) / .6;
      if (u <= 0 || u >= 1) continue;
      final e = Curves.easeOutCubic.transform(u);
      final alpha = u < .6 ? 1.0 : (1 - (u - .6) / .4).clamp(0.0, 1.0);
      _note(
        canvas,
        110 + _dirs[i] * e,
        136 - 150 * e,
        _rots[i] * u,
        alpha.toDouble(),
      );
    }

    // front pocket
    final front = RRect.fromRectAndRadius(
      const Rect.fromLTWH(28, 118, 164, 74),
      const Radius.circular(18),
    );
    canvas.drawRRect(
      front,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF8A68F2), Color(0xFF5A34C9)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(front.outerRect),
    );
    // stitch
    final stitch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Colors.white.withValues(alpha: .35);
    final stitchPath = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(36, 126, 148, 58),
          const Radius.circular(12),
        ),
      );
    for (final m in stitchPath.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), stitch);
        d += 10;
      }
    }
    // clasp
    canvas.drawCircle(
      const Offset(170, 155),
      12,
      Paint()..color = const Color(0xFFFFC83D),
    );
    canvas.drawCircle(
      const Offset(170, 155),
      12,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFB77900),
    );
    canvas.drawCircle(
      const Offset(170, 155),
      4.5,
      Paint()..color = const Color(0xFFFFF1B8),
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(WalletPainter old) => old.t != t;
}
