import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/colors.dart';

/// 4 种盖章样式的剪影（96×96 坐标系，与原型 index.html 的 MARKS 一致）。
Path _markPath(StampMark mark) {
  switch (mark) {
    case StampMark.mountain:
      return Path()
        ..moveTo(28, 44)
        ..lineTo(38, 30)
        ..lineTo(44, 38)
        ..lineTo(48, 32)
        ..lineTo(56, 44)
        ..close()
        ..moveTo(34, 44)
        ..lineTo(62, 44)
        ..lineTo(62, 47)
        ..lineTo(34, 47)
        ..close();
    case StampMark.water:
      return Path()
        ..moveTo(26, 36)
        ..cubicTo(32, 30, 38, 30, 44, 36)
        ..cubicTo(50, 42, 56, 42, 62, 36)
        ..lineTo(62, 40)
        ..cubicTo(56, 46, 50, 46, 44, 40)
        ..cubicTo(38, 34, 32, 34, 26, 40)
        ..close()
        ..moveTo(28, 44)
        ..cubicTo(34, 40, 40, 40, 46, 44)
        ..cubicTo(52, 48, 58, 48, 64, 44)
        ..lineTo(64, 47)
        ..cubicTo(58, 51, 52, 51, 46, 47)
        ..cubicTo(40, 43, 34, 43, 28, 47)
        ..close();
    case StampMark.city:
      return Path()
        ..addRect(const Rect.fromLTWH(30, 36, 10, 12))
        ..addRect(const Rect.fromLTWH(42, 28, 12, 20))
        ..addRect(const Rect.fromLTWH(56, 34, 10, 14))
        ..moveTo(42, 28)
        ..lineTo(48, 22)
        ..lineTo(54, 28)
        ..close();
    case StampMark.sea:
      return Path()
        ..moveTo(30, 42)
        ..cubicTo(34, 37, 38, 37, 42, 42)
        ..cubicTo(46, 47, 50, 47, 54, 42)
        ..lineTo(54, 46)
        ..cubicTo(50, 41, 46, 41, 42, 46)
        ..cubicTo(38, 51, 34, 51, 30, 46)
        ..close();
    case StampMark.temple:
      return Path()
        ..moveTo(36, 44)
        ..lineTo(60, 44)
        ..lineTo(58, 39)
        ..lineTo(38, 39)
        ..close()
        ..moveTo(39, 39)
        ..lineTo(57, 39)
        ..lineTo(54, 34)
        ..lineTo(42, 34)
        ..close()
        ..moveTo(43, 34)
        ..lineTo(53, 34)
        ..lineTo(50, 29)
        ..lineTo(46, 29)
        ..close()
        ..moveTo(48, 29)
        ..lineTo(48, 24)
        ..lineTo(46.5, 27)
        ..lineTo(49.5, 27)
        ..close();
    case StampMark.food:
      return Path()
        ..moveTo(32, 42)
        ..lineTo(64, 42)
        ..lineTo(60, 47)
        ..lineTo(36, 47)
        ..close()
        ..moveTo(42, 47)
        ..lineTo(54, 47)
        ..lineTo(54, 50)
        ..lineTo(42, 50)
        ..close()
        ..moveTo(46, 28)
        ..lineTo(48, 28)
        ..lineTo(53, 41)
        ..lineTo(51, 41)
        ..close()
        ..moveTo(52, 28)
        ..lineTo(54, 28)
        ..lineTo(58, 41)
        ..lineTo(56, 41)
        ..close();
    case StampMark.snow:
      return Path()
        ..moveTo(30, 44)
        ..lineTo(40, 30)
        ..lineTo(46, 36)
        ..lineTo(50, 31)
        ..lineTo(62, 44)
        ..close()
        ..moveTo(40, 30)
        ..lineTo(44, 34)
        ..lineTo(39, 34)
        ..close()
        ..moveTo(50, 31)
        ..lineTo(54, 35)
        ..lineTo(48, 35)
        ..close();
    case StampMark.town:
      return Path()
        ..moveTo(30, 38)
        ..quadraticBezierTo(48, 30, 66, 38)
        ..lineTo(60, 40)
        ..lineTo(36, 40)
        ..close()
        ..moveTo(36, 40)
        ..lineTo(60, 40)
        ..lineTo(60, 47)
        ..lineTo(36, 47)
        ..close()
        ..moveTo(44, 47)
        ..lineTo(52, 47)
        ..lineTo(52, 43)
        ..lineTo(44, 43)
        ..close();
    case StampMark.custom:
      return Path();
  }
}

TextPainter _layoutText(
  String text,
  double fontSize,
  FontWeight weight,
  Color color,
) {
  return TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        color: color,
        fontSize: fontSize,
        fontWeight: weight,
        letterSpacing: 1.2,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
}

void _paintBaseline(
  Canvas canvas,
  TextPainter painter,
  double centerX,
  double baselineY,
) {
  painter.paint(
    canvas,
    Offset(
      centerX - painter.width / 2,
      baselineY -
          painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
    ),
  );
}

double _cityFontSize(String city) {
  final len = city.runes.length;
  if (len <= 3) return 15;
  if (len <= 4) return 12.5;
  // 长地名按内圈可容纳宽度动态压缩，保证完整显示不截断
  final size = 62.0 / len - 1.2;
  return size.clamp(8.0, 11.5);
}

/// 印泥色随章形变化：朱砂、靛青、松烟、古铜。
Color inkForMark(StampMark mark, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  switch (mark) {
    case StampMark.water:
    case StampMark.sea:
      return dark ? const Color(0xFF9EC4E0) : const Color(0xFF1E4D7B);
    case StampMark.city:
    case StampMark.town:
      return dark ? const Color(0xFFD8D3C8) : const Color(0xFF2A2824);
    case StampMark.food:
    case StampMark.snow:
      return dark ? const Color(0xFFE0B070) : const Color(0xFF7A4E24);
    case StampMark.mountain:
    case StampMark.temple:
    case StampMark.custom:
      return dark ? const Color(0xFFE07A68) : const Color(0xFF8E3428);
  }
}

enum _StampFrame { circle, oval, visa, octagon, wavy }

_StampFrame _frameOf(StampMark mark) {
  switch (mark) {
    case StampMark.water:
    case StampMark.sea:
      return _StampFrame.oval;
    case StampMark.city:
    case StampMark.town:
      return _StampFrame.visa;
    case StampMark.temple:
      return _StampFrame.octagon;
    case StampMark.food:
      return _StampFrame.wavy;
    case StampMark.mountain:
    case StampMark.snow:
    case StampMark.custom:
      return _StampFrame.circle;
  }
}

void _paintFrame(Canvas canvas, Offset c, double scale, Color color, StampMark mark) {
  final stroke = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4 * scale
    ..strokeCap = StrokeCap.round;
  final thin = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.1 * scale;
  switch (_frameOf(mark)) {
    case _StampFrame.circle:
      canvas.drawCircle(c, 41 * scale, stroke);
      canvas.drawCircle(c, 33 * scale, thin);
      final dot = Paint()..color = color;
      for (var i = 0; i < 26; i++) {
        final a = 2 * math.pi * i / 26;
        canvas.drawCircle(
          Offset(c.dx + 45 * scale * math.cos(a), c.dy + 45 * scale * math.sin(a)),
          1.5 * scale,
          dot,
        );
      }
    case _StampFrame.oval:
      final outer = Rect.fromCenter(center: c, width: 86 * scale, height: 68 * scale);
      final inner = Rect.fromCenter(center: c, width: 72 * scale, height: 54 * scale);
      canvas.drawOval(outer, stroke);
      canvas.drawOval(inner, thin);
      final wing = Paint()
        ..color = color
        ..strokeWidth = 1.2 * scale
        ..style = PaintingStyle.stroke;
      canvas.drawLine(
        Offset(c.dx - 28 * scale, c.dy),
        Offset(c.dx - 16 * scale, c.dy),
        wing,
      );
      canvas.drawLine(
        Offset(c.dx + 16 * scale, c.dy),
        Offset(c.dx + 28 * scale, c.dy),
        wing,
      );
    case _StampFrame.visa:
      final outer = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: 78 * scale, height: 86 * scale),
        Radius.circular(4 * scale),
      );
      final inner = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: 68 * scale, height: 76 * scale),
        Radius.circular(2 * scale),
      );
      canvas.drawRRect(outer, stroke);
      canvas.drawRRect(inner, thin);
    case _StampFrame.octagon:
      Path poly(double r) {
        final path = Path();
        for (var i = 0; i < 8; i++) {
          final a = -math.pi / 8 + 2 * math.pi * i / 8;
          final o = Offset(c.dx + r * scale * math.cos(a), c.dy + r * scale * math.sin(a));
          if (i == 0) {
            path.moveTo(o.dx, o.dy);
          } else {
            path.lineTo(o.dx, o.dy);
          }
        }
        path.close();
        return path;
      }
      canvas.drawPath(poly(42), stroke);
      canvas.drawPath(poly(34), thin);
    case _StampFrame.wavy:
      canvas.drawCircle(c, 40 * scale, stroke);
      canvas.drawCircle(c, 33 * scale, thin);
      final wave = Path();
      for (var i = 0; i <= 48; i++) {
        final a = 2 * math.pi * i / 48;
        final wobble = 2.2 * scale * math.sin(a * 8);
        final o = Offset(
          c.dx + (44 * scale + wobble) * math.cos(a),
          c.dy + (44 * scale + wobble) * math.sin(a),
        );
        if (i == 0) {
          wave.moveTo(o.dx, o.dy);
        } else {
          wave.lineTo(o.dx, o.dy);
        }
      }
      wave.close();
      canvas.drawPath(wave, thin);
  }
}

/// 绘制一枚旅行印章：外框随章形变化，印泥带渗纸缺口。
class StampPainter extends CustomPainter {
  const StampPainter({
    required this.color,
    required this.mark,
    required this.city,
    required this.year,
    required this.month,
    this.customImage,
  });

  final Color color;
  final StampMark mark;
  final String city;
  final int year;
  final int month;
  final ui.Image? customImage;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final scale = s / 96;
    final c = Offset(size.width / 2, size.height / 2);

    // 把全部墨色画进一个图层，最后叠「印泥渐变」模拟盖章的墨迹不均。
    canvas.saveLayer(Offset.zero & size, Paint());

    _paintFrame(canvas, c, scale, color, mark);

    // 3. 剪影（顶部）；自定义样式留空，LOGO 在印泥效果之后用原色绘制
    if (mark != StampMark.custom) {
      canvas.save();
      canvas.translate(c.dx - 48 * scale, c.dy - 50 * scale);
      canvas.scale(scale);
      canvas.drawPath(_markPath(mark), Paint()..color = color);
      canvas.restore();
    }

    // 4. 城市名（中部）
    final cityPainter = _layoutText(
      city,
      _cityFontSize(city) * scale,
      FontWeight.w700,
      color,
    );
    _paintBaseline(canvas, cityPainter, c.dx, c.dy + 14 * scale);

    // 5. 日期（底部，下加细横线像邮戳）
    final datePainter = _layoutText(
      '$year · ${month.toString().padLeft(2, '0')}',
      8.5 * scale,
      FontWeight.w500,
      color,
    );
    _paintBaseline(canvas, datePainter, c.dx, c.dy + 27 * scale);
    canvas.drawLine(
      Offset(c.dx - 11 * scale, c.dy + 31 * scale),
      Offset(c.dx + 11 * scale, c.dy + 31 * scale),
      Paint()
        ..color = color
        ..strokeWidth = 0.8 * scale
        ..strokeCap = StrokeCap.round,
    );

    // 6. 印泥渐变：中心略实、边缘略虚
    final grad = Paint()
      ..blendMode = BlendMode.srcIn
      ..shader = RadialGradient(
        center: const Alignment(-0.25, -0.25),
        radius: 0.95,
        colors: [color, color.withValues(alpha: 0.72)],
      ).createShader(Rect.fromCircle(center: c, radius: 48 * scale));
    canvas.drawRect(Offset.zero & size, grad);

    final rnd = math.Random(city.hashCode ^ mark.index);
    final nick = Paint()..blendMode = BlendMode.dstOut;
    for (var i = 0; i < 16; i++) {
      nick.color = Colors.black.withValues(alpha: 0.35 + rnd.nextDouble() * 0.45);
      canvas.drawCircle(
        Offset(
          c.dx + (rnd.nextDouble() - 0.5) * 72 * scale,
          c.dy + (rnd.nextDouble() - 0.5) * 72 * scale,
        ),
        (0.5 + rnd.nextDouble() * 1.3) * scale,
        nick,
      );
    }

    canvas.restore();

    // 7. 自定义文旅 LOGO：印泥渐变/缺口之后用原色绘制，保留 LOGO 自身配色
    if (mark == StampMark.custom && customImage != null) {
      _paintCustomImage(canvas, c, scale);
    }
  }

  /// 把用户上传的文旅 LOGO 裁成内圈圆形，保留原图配色，并圈一圈细墨线。
  void _paintCustomImage(Canvas canvas, Offset c, double scale) {
    final img = customImage!;
    final radius = 20 * scale;
    final center = Offset(c.dx, c.dy - 20 * scale);
    final dst = Rect.fromCircle(center: center, radius: radius);
    final iw = img.width.toDouble();
    final ih = img.height.toDouble();
    final coverScale = math.max((radius * 2) / iw, (radius * 2) / ih);
    final sw = (radius * 2) / coverScale;
    final sh = (radius * 2) / coverScale;
    final src = Rect.fromLTWH((iw - sw) / 2, (ih - sh) / 2, sw, sh);
    canvas.save();
    canvas.clipPath(Path()..addOval(dst));
    canvas.drawImageRect(img, src, dst, Paint());
    canvas.restore();
    canvas.drawCircle(
      center,
      radius + 1.2 * scale,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * scale,
    );
  }

  @override
  bool shouldRepaint(covariant StampPainter old) =>
      old.color != color ||
      old.mark != mark ||
      old.city != city ||
      old.year != year ||
      old.month != month ||
      old.customImage != customImage;
}

/// 一枚印章的小部件（带手盖旋转角；自定义样式加载用户图片）。
class StampView extends StatefulWidget {
  const StampView({
    super.key,
    required this.stamp,
    this.size = 96,
    this.color,
  });

  final Stamp stamp;
  final double size;
  final Color? color;

  @override
  State<StampView> createState() => _StampViewState();
}

class _StampViewState extends State<StampView> {
  ui.Image? _customImage;

  @override
  void initState() {
    super.initState();
    _loadCustom();
  }

  @override
  void didUpdateWidget(covariant StampView old) {
    super.didUpdateWidget(old);
    if (old.stamp.customMarkPath != widget.stamp.customMarkPath) {
      _customImage = null;
      _loadCustom();
    }
  }

  Future<void> _loadCustom() async {
    final path = widget.stamp.customMarkPath;
    if (widget.stamp.mark != StampMark.custom ||
        path == null ||
        path.isEmpty) {
      return;
    }
    final img = await _decodeImage(path);
    if (mounted) setState(() => _customImage = img);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Transform.rotate(
        angle: widget.stamp.rot * math.pi / 180,
        child: CustomPaint(
          painter: StampPainter(
            color: widget.color ??
                (widget.stamp.customColor != null
                    ? Color(widget.stamp.customColor!)
                    : inkForMark(
                        widget.stamp.mark, Theme.of(context).brightness)),
            mark: widget.stamp.mark,
            city: widget.stamp.city,
            year: widget.stamp.year,
            month: widget.stamp.month,
            customImage: _customImage,
          ),
        ),
      ),
    );
  }
}

Future<ui.Image?> _decodeImage(String path) async {
  try {
    final file = File(path);
    if (!file.existsSync()) return null;
    final bytes = await file.readAsBytes();
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    return frame.image;
  } catch (_) {
    return null;
  }
}

/// 「沿海线」主题徽章：未点亮是虚线占位章，点亮后是实心徽章并带呼吸光圈。
class CoastalStamp extends StatefulWidget {
  const CoastalStamp({
    super.key,
    required this.left,
    required this.locked,
    this.size = 96,
  });

  final int left;
  final bool locked;
  final double size;

  @override
  State<CoastalStamp> createState() => _CoastalStampState();
}

class _CoastalStampState extends State<CoastalStamp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void initState() {
    super.initState();
    if (!widget.locked) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant CoastalStamp old) {
    super.didUpdateWidget(old);
    if (old.locked && !widget.locked) {
      _c.repeat(reverse: true);
    } else if (!old.locked && widget.locked) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = widget.locked ? 0.0 : _c.value;
          return Transform.scale(
            scale: 1.0 + 0.04 * t,
            child: CustomPaint(
              painter: _CoastalPainter(
                color: widget.locked ? p.stampRed : p.warm,
                left: widget.left,
                locked: widget.locked,
                glow: t,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CoastalPainter extends CustomPainter {
  const _CoastalPainter({
    required this.color,
    required this.left,
    required this.locked,
    this.glow = 0.0,
  });

  final Color color;
  final int left;
  final bool locked;
  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final scale = s / 96;
    final c = Offset(size.width / 2, size.height / 2);

    if (glow > 0.001) {
      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.20 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 10 * scale);
      canvas.drawCircle(c, 42 * scale, glowPaint);
    }

    final outer = Paint()
      ..color = locked ? color.withValues(alpha: .55) : color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2 * scale;
    canvas.drawCircle(c, 44 * scale, outer);

    if (locked) {
      final dash = Paint()
        ..color = color.withValues(alpha: .5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * scale;
      final inner = Path()
        ..addOval(Rect.fromCircle(center: c, radius: 36 * scale));
      for (final metric in inner.computeMetrics()) {
        var d = 0.0;
        while (d < metric.length) {
          canvas.drawPath(
            metric.extractPath(d, math.min(d + 4 * scale, metric.length)),
            dash,
          );
          d += 8 * scale;
        }
      }
    } else {
      final inner = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * scale;
      canvas.drawCircle(c, 36 * scale, inner);
    }

    final titlePainter = _layoutText(
      '沿海线',
      13 * scale,
      FontWeight.w700,
      locked ? color.withValues(alpha: .65) : color,
    );
    _paintBaseline(canvas, titlePainter, c.dx, c.dy + 8 * scale);
    final subPainter = _layoutText(
      locked ? '再集 $left 城' : '已点亮',
      9 * scale,
      FontWeight.w500,
      locked ? color.withValues(alpha: .55) : color,
    );
    _paintBaseline(canvas, subPainter, c.dx, c.dy + 22 * scale);
  }

  @override
  bool shouldRepaint(covariant _CoastalPainter old) =>
      old.color != color ||
      old.left != left ||
      old.locked != locked ||
      old.glow != glow;
}
