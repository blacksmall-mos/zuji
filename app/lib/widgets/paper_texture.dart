import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/colors.dart';

/// 细纤维和墨点，叠在纸色上，让印章看起来盖在纸上。
class PaperTexture extends StatelessWidget {
  const PaperTexture({super.key, this.seed = 12});

  final int seed;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: CustomPaint(
        painter: _FiberPainter(ink: p.ink, dark: dark, seed: seed),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _FiberPainter extends CustomPainter {
  const _FiberPainter({
    required this.ink,
    required this.dark,
    required this.seed,
  });

  final Color ink;
  final bool dark;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rnd = math.Random(seed);
    final area = size.width * size.height;
    final fibers = (area / 260).round().clamp(70, 520);
    final specks = (area / 420).round().clamp(40, 280);
    final fiber = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < fibers; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final len = 3 + rnd.nextDouble() * (dark ? 8 : 12);
      final a = rnd.nextDouble() * math.pi;
      fiber
        ..color = ink.withValues(alpha: dark ? 0.035 + rnd.nextDouble() * 0.04 : 0.045 + rnd.nextDouble() * 0.05)
        ..strokeWidth = 0.4 + rnd.nextDouble() * 0.5;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + math.cos(a) * len, y + math.sin(a) * len * 0.45),
        fiber,
      );
    }
    final speck = Paint();
    for (var i = 0; i < specks; i++) {
      speck.color = ink.withValues(
        alpha: dark ? 0.03 + rnd.nextDouble() * 0.04 : 0.04 + rnd.nextDouble() * 0.05,
      );
      canvas.drawCircle(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
        0.35 + rnd.nextDouble() * 0.7,
        speck,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FiberPainter old) =>
      old.ink != ink || old.dark != dark || old.seed != seed;
}
