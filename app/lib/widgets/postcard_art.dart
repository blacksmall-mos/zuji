import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/colors.dart';

/// 没有照片时的明信片正面：内框、邮票、邮戳和线条风景。
class PostcardArt extends StatelessWidget {
  const PostcardArt({
    super.key,
    required this.memory,
    required this.colors,
    this.height = 150,
  });

  final Memory memory;
  final List<Color> colors;
  final double height;

  @override
  Widget build(BuildContext context) {
    // 插画渐变始终是浅色系，深色模式下也用浅色主题的墨色，保证对比度。
    final p = AppPalette.light;
    final place = memory.title.split('·').first.trim();
    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
        ),
        child: CustomPaint(
          painter: _PostcardPainter(
            icon: memory.icon,
            place: place.isEmpty ? '旅途' : place,
            meta: memory.meta,
            ink: p.ink,
            red: p.stampRed,
          ),
        ),
      ),
    );
  }
}

class _PostcardPainter extends CustomPainter {
  const _PostcardPainter({
    required this.icon,
    required this.place,
    required this.meta,
    required this.ink,
    required this.red,
  });

  final MemoryIcon icon;
  final String place;
  final String meta;
  final Color ink;
  final Color red;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Paint()
      ..color = ink.withValues(alpha: .28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final inner = RRect.fromRectAndRadius(
      Rect.fromLTWH(10, 10, size.width - 20, size.height - 20),
      const Radius.circular(4),
    );
    canvas.drawRRect(inner, frame);

    _landscape(canvas, size);

    final stamp = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width - 62, 18, 40, 48),
      const Radius.circular(2),
    );
    canvas.drawRRect(
      stamp,
      Paint()
        ..color = red.withValues(alpha: .8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final scallop = Paint()
      ..color = red.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (var i = 0; i < 8; i++) {
      final y = 22.0 + i * 5.2;
      canvas.drawLine(
        Offset(size.width - 58, y),
        Offset(size.width - 26, y),
        scallop,
      );
    }

    final wave = Path();
    final cx = size.width - 42;
    final cy = 42.0;
    for (var i = 0; i <= 18; i++) {
      final a = i / 18 * math.pi * 2;
      final r = 16 + 2.2 * math.sin(a * 5);
      final o = Offset(cx + r * math.cos(a), cy + r * 0.72 * math.sin(a));
      if (i == 0) {
        wave.moveTo(o.dx, o.dy);
      } else {
        wave.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(
      wave,
      Paint()
        ..color = ink.withValues(alpha: .35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    _text(canvas, place, Offset(22, size.height - 36), 13, FontWeight.w700);
    _text(canvas, meta, Offset(22, size.height - 20), 10, FontWeight.w500, alpha: .62);
  }

  void _landscape(Canvas canvas, Size size) {
    final line = Paint()
      ..color = ink.withValues(alpha: .42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    final base = size.height * 0.62;
    switch (icon) {
      case MemoryIcon.mountain:
        final hills = Path()
          ..moveTo(24, base + 8)
          ..lineTo(58, base - 28)
          ..lineTo(78, base - 8)
          ..lineTo(108, base - 36)
          ..lineTo(150, base + 10);
        canvas.drawPath(hills, line);
      case MemoryIcon.sea:
        for (var i = 0; i < 3; i++) {
          final y = base - 16 + i * 10;
          final wave = Path()..moveTo(28, y);
          for (var x = 28.0; x <= size.width * 0.62; x += 16) {
            wave.quadraticBezierTo(x + 4, y - 6, x + 8, y);
            wave.quadraticBezierTo(x + 12, y + 6, x + 16, y);
          }
          canvas.drawPath(wave, line);
        }
      case MemoryIcon.postcard:
        canvas.drawLine(Offset(28, base), Offset(size.width * 0.55, base), line);
        canvas.drawCircle(Offset(size.width * 0.42, base - 22), 8, line);
        final roof = Path()
          ..moveTo(36, base)
          ..lineTo(52, base - 16)
          ..lineTo(78, base);
        canvas.drawPath(roof, line);
    }
  }

  void _text(
    Canvas canvas,
    String text,
    Offset origin,
    double size,
    FontWeight weight, {
    double alpha = .78,
  }) {
    if (text.isEmpty) return;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: ink.withValues(alpha: alpha),
          fontSize: size,
          fontWeight: weight,
          letterSpacing: 0.6,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 180);
    painter.paint(canvas, origin);
  }

  @override
  bool shouldRepaint(covariant _PostcardPainter old) =>
      old.icon != icon || old.place != place || old.meta != meta || old.ink != ink;
}
