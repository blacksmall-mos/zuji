import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/colors.dart';
import '../theme/fonts.dart';
import 'stamp.dart';

/// 启动首帧动画：暖光起势 → 折纸纸飞机飞行 → 折叠成旅行印章 → 文案淡入。
/// 纯 Flutter 绘制，不引入 Rive/Lottie；轻触可跳过；系统减弱动态时只展示静态画面。
class BrandSplash extends StatefulWidget {
  const BrandSplash({super.key, this.onFinished});

  final VoidCallback? onFinished;

  @override
  State<BrandSplash> createState() => _BrandSplashState();
}

class _BrandSplashState extends State<BrandSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;
  bool _notified = false;
  bool _reduced = false;
  Timer? _reducedTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && !_reduced) {
          _notifyFinished();
        }
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduced) {
      _controller.value = 1;
      // 静态首帧停留片刻，再接首页
      _reducedTimer = Timer(
        const Duration(milliseconds: 1200),
        _notifyFinished,
      );
    } else {
      _controller.forward();
    }
  }

  void _notifyFinished() {
    if (_notified) return;
    _notified = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onFinished?.call();
    });
  }

  void _skip() {
    _controller.value = 1;
    _notifyFinished();
  }

  @override
  void dispose() {
    _reducedTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Scaffold(
      backgroundColor: p.paper,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _skip,
        child: Semantics(
          button: true,
          label: '点击跳过启动动画',
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              final titleT =
                  Curves.easeOutCubic.transform(_seg(t, 0.70, 0.90));
              final subT = Curves.easeOutCubic.transform(_seg(t, 0.78, 0.96));
              final sloganT =
                  Curves.easeOutCubic.transform(_seg(t, 0.86, 1.0));
              final skipT = (1 - _seg(t, 0.86, 1.0)).clamp(0.0, 1.0);
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _LaunchPainter(t: t, palette: p),
                    ),
                  ),
                  Align(
                    alignment: const Alignment(0, 0.26),
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.3,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Opacity(
                            opacity: titleT,
                            child: Transform.translate(
                              offset: Offset(0, 14 * (1 - titleT)),
                              child: Text(
                                '足迹',
                                style: AppFonts.title(
                                  p.ink,
                                  size: 36,
                                  spacing: 6,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Opacity(
                            opacity: subT,
                            child: Transform.translate(
                              offset: Offset(0, 10 * (1 - subT)),
                              child: Text(
                                '云游集章册',
                                style: AppFonts.title(
                                  p.ink2,
                                  size: 14,
                                  spacing: 3,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Opacity(
                            opacity: sloganT,
                            child: Transform.translate(
                              offset: Offset(0, 8 * (1 - sloganT)),
                              child: Text(
                                '步履赴云川，帧里藏山河',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: p.ink3,
                                  fontSize: 12,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 28,
                    child: Opacity(
                      opacity: skipT * 0.75,
                      child: Text(
                        '轻触屏幕跳过',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: p.ink3,
                          fontSize: 11,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

double _seg(double t, double start, double end) {
  if (end <= start) return t >= end ? 1 : 0;
  return ((t - start) / (end - start)).clamp(0.0, 1.0);
}

/// 画暖光、纸飞机、拖尾、印章与光弧。
class _LaunchPainter extends CustomPainter {
  _LaunchPainter({required this.t, required this.palette});

  final double t;
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.40);
    final p = palette;

    final glow = _seg(t, 0.0, 0.20);
    if (glow > 0) {
      final radius = 70 + 150 * glow;
      final shader = RadialGradient(
        colors: [
          p.gold.withValues(alpha: 0.32 * glow),
          p.warm.withValues(alpha: 0.16 * glow),
          p.warm.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: radius));
      canvas.drawCircle(c, radius, Paint()..shader = shader);
    }

    final appear = _seg(t, 0.12, 0.28);
    final fly = Curves.easeInOutCubic.transform(_seg(t, 0.14, 0.55));
    final fold = _seg(t, 0.55, 0.70);
    final planeAlpha = (appear * (1 - fold)).clamp(0.0, 1.0);
    final start = c + const Offset(-78, 58);
    final control = c + const Offset(-66, -52);
    final end = c + const Offset(2, -14);
    Offset path(double u) {
      final inv = 1 - u;
      return start * (inv * inv) + control * (2 * inv * u) + end * (u * u);
    }

    if (planeAlpha > 0) {
      // 拖尾光粒
      for (var k = 1; k <= 7; k++) {
        final u = fly - k * 0.075;
        if (u <= 0) continue;
        final pos = path(u);
        final a = (1 - k / 8) * planeAlpha * 0.7;
        canvas.drawCircle(
          pos,
          3.6 - k * 0.28,
          Paint()..color = p.warm.withValues(alpha: a),
        );
      }

      final pos = path(fly);
      final rot = math.sin(fly * math.pi) * -0.35 + fold * 0.9;
      final scale = (0.72 + 0.30 * fly) * (1 - 0.72 * fold);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(rot);
      canvas.scale(scale);
      final upper = Path()
        ..moveTo(62, 0)
        ..lineTo(-46, -34)
        ..lineTo(-10, 2)
        ..close();
      final lower = Path()
        ..moveTo(62, 0)
        ..lineTo(-10, 2)
        ..lineTo(-46, 30)
        ..close();
      final lightFacet = Color.lerp(p.gold, Colors.white, 0.55)!;
      final darkFacet = Color.lerp(p.gold, p.ink, 0.42)!;
      canvas.drawPath(
        upper,
        Paint()..color = lightFacet.withValues(alpha: planeAlpha),
      );
      canvas.drawPath(
        lower,
        Paint()..color = darkFacet.withValues(alpha: planeAlpha),
      );
      canvas.drawLine(
        const Offset(62, 0),
        const Offset(-10, 2),
        Paint()
          ..color = p.ink.withValues(alpha: 0.35 * planeAlpha)
          ..strokeWidth = 1.2,
      );
      canvas.restore();
    }

    final stampT = _seg(t, 0.56, 0.84);
    if (stampT > 0) {
      final scale = 0.55 + 0.80 * Curves.easeOutBack.transform(stampT);
      final alpha = stampT.clamp(0.0, 1.0);

      // 落章瞬间向外扩散的光弧
      final arc = _seg(t, 0.60, 0.96);
      if (arc > 0) {
        final ring = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0 * (1 - arc) + 0.6
          ..color = p.stampRed.withValues(alpha: 0.45 * (1 - arc));
        canvas.drawCircle(c, 58 + 88 * arc, ring);
        final ring2 = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = p.gold.withValues(alpha: 0.35 * (1 - arc));
        canvas.drawCircle(c, 70 + 120 * arc, ring2);
      }

      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(-0.16 + 0.10 * stampT);
      canvas.scale(scale);
      canvas.translate(-48, -48);
      final now = DateTime.now();
      StampPainter(
        color: p.stampRed.withValues(alpha: alpha),
        mark: StampMark.mountain,
        city: '云游',
        year: now.year,
        month: now.month,
      ).paint(canvas, const Size(96, 96));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _LaunchPainter old) =>
      old.t != t || old.palette != palette;
}
