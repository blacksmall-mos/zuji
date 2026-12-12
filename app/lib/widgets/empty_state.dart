import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/fonts.dart';

enum EmptyKind { stamp, postcard, wish }

/// 空白页：一小幅墨线插画和一句引导。
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.kind,
    required this.title,
    required this.body,
    this.compact = false,
  });

  final EmptyKind kind;
  final String title;
  final String body;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final art = compact ? 72.0 : 108.0;
    return Semantics(
      label: '$title。$body',
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, compact ? 8 : 28, 20, compact ? 8 : 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: art,
              height: art,
              child: CustomPaint(
                painter: _EmptyArtPainter(kind: kind, ink: p.ink2, red: p.stampRed),
              ),
            ),
            SizedBox(height: compact ? 8 : 14),
            Text(title, textAlign: TextAlign.center, style: AppFonts.title(p.ink, size: compact ? 18 : 22, spacing: 1)),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.ink2, fontSize: 13, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyArtPainter extends CustomPainter {
  const _EmptyArtPainter({
    required this.kind,
    required this.ink,
    required this.red,
  });

  final EmptyKind kind;
  final Color ink;
  final Color red;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final c = Offset(size.width / 2, size.height / 2);
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    switch (kind) {
      case EmptyKind.stamp:
        canvas.drawCircle(c, s * 0.34, stroke);
        canvas.drawCircle(c, s * 0.26, stroke..strokeWidth = 0.8);
        final dash = Paint()
          ..color = red.withValues(alpha: .85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3;
        final ring = Path()..addOval(Rect.fromCircle(center: c, radius: s * 0.42));
        for (final metric in ring.computeMetrics()) {
          var d = 0.0;
          while (d < metric.length) {
            canvas.drawPath(metric.extractPath(d, math.min(d + 5, metric.length)), dash);
            d += 9;
          }
        }
      case EmptyKind.postcard:
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: s * 0.78, height: s * 0.56),
          const Radius.circular(6),
        );
        canvas.drawRRect(rect, stroke);
        canvas.drawLine(
          Offset(c.dx - s * 0.22, c.dy - s * 0.06),
          Offset(c.dx + s * 0.16, c.dy - s * 0.06),
          stroke,
        );
        canvas.drawLine(
          Offset(c.dx - s * 0.22, c.dy + s * 0.08),
          Offset(c.dx + s * 0.08, c.dy + s * 0.08),
          stroke..strokeWidth = 0.8,
        );
        canvas.drawCircle(
          Offset(c.dx + s * 0.24, c.dy - s * 0.08),
          s * 0.08,
          Paint()
            ..color = red
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3,
        );
      case EmptyKind.wish:
        final path = Path()
          ..moveTo(c.dx - s * 0.28, c.dy + s * 0.18)
          ..quadraticBezierTo(c.dx - s * 0.05, c.dy - s * 0.22, c.dx + s * 0.22, c.dy - s * 0.02)
          ..quadraticBezierTo(c.dx + s * 0.32, c.dy + s * 0.08, c.dx + s * 0.18, c.dy + s * 0.22);
        final dashed = Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round;
        for (final metric in path.computeMetrics()) {
          var d = 0.0;
          while (d < metric.length) {
            canvas.drawPath(metric.extractPath(d, math.min(d + 6, metric.length)), dashed);
            d += 10;
          }
        }
        canvas.drawCircle(Offset(c.dx + s * 0.18, c.dy + s * 0.22), 3.2, Paint()..color = red);
    }
  }

  @override
  bool shouldRepaint(covariant _EmptyArtPainter old) =>
      old.kind != kind || old.ink != ink || old.red != red;
}
