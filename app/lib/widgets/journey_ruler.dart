import 'package:flutter/material.dart';

import '../theme/colors.dart';

/// 集章进度画成一把行程尺：刻度、里程碑和当前落点。
class JourneyRuler extends StatelessWidget {
  const JourneyRuler({
    super.key,
    required this.count,
    required this.goal,
    required this.milestone,
    required this.milestoneLabel,
  });

  final int count;
  final int goal;
  final int milestone;
  final String milestoneLabel;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final value = goal <= 0 ? 0.0 : (count / goal).clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 36,
              width: double.infinity,
              child: CustomPaint(
                painter: _RulerPainter(
                  progress: t,
                  goal: goal,
                  milestone: milestone,
                  ink: p.ink3,
                  warm: p.warm,
                  red: p.stampRed,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text('出发', style: TextStyle(color: p.ink3, fontSize: 11)),
                const Spacer(),
                Text(
                  milestoneLabel,
                  style: TextStyle(
                    color: count >= milestone ? p.warm : p.ink3,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text('$goal 城', style: TextStyle(color: p.ink3, fontSize: 11)),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _RulerPainter extends CustomPainter {
  const _RulerPainter({
    required this.progress,
    required this.goal,
    required this.milestone,
    required this.ink,
    required this.warm,
    required this.red,
  });

  final double progress;
  final int goal;
  final int milestone;
  final Color ink;
  final Color warm;
  final Color red;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height * 0.62;
    final track = Paint()
      ..color = ink.withValues(alpha: .35)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), track);

    final filled = Paint()
      ..color = warm
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    final endX = size.width * progress;
    if (endX > 1) {
      canvas.drawLine(Offset(0, y), Offset(endX, y), filled);
    }

    final tick = Paint()
      ..color = ink.withValues(alpha: .55)
      ..strokeWidth = 1;
    final steps = goal.clamp(1, 24);
    for (var i = 0; i <= steps; i++) {
      final x = size.width * i / steps;
      final major = i == 0 || i == steps || i == milestone;
      canvas.drawLine(
        Offset(x, y - (major ? 8 : 4)),
        Offset(x, y + (major ? 3 : 2)),
        tick,
      );
    }

    if (milestone > 0 && milestone < goal) {
      final mx = size.width * milestone / goal;
      canvas.drawCircle(
        Offset(mx, y),
        3.2,
        Paint()..color = progress * goal >= milestone ? warm : ink,
      );
    }

    canvas.drawCircle(Offset(endX, y), 6.5, Paint()..color = red);
    canvas.drawCircle(
      Offset(endX, y),
      3,
      Paint()..color = const Color(0xFFF6F4EF),
    );
  }

  @override
  bool shouldRepaint(covariant _RulerPainter old) =>
      old.progress != progress ||
      old.goal != goal ||
      old.milestone != milestone;
}
