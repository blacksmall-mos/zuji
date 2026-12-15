import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/fonts.dart';

/// 启动首帧动画：暖光起势 → 品牌邮戳 Logo 落印 → 光弧扩散 → 文案淡入。
/// Logo 来自 assets/branding/logo_transparent.png，随主题墨色染色；
/// 轻触可跳过；系统减弱动态时只展示静态画面。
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
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 2400),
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
    final logoSize = (MediaQuery.sizeOf(context).shortestSide * 0.52)
        .clamp(180.0, 250.0)
        .toDouble();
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
              final logoT = _seg(t, 0.04, 0.30);
              final logoCurve = Curves.easeOutCubic.transform(
                _seg(t, 0.04, 0.48),
              );
              final logoScale =
                  0.84 +
                  0.16 * Curves.easeOutBack.transform(_seg(t, 0.04, 0.48));
              final logoRot = -0.10 + 0.10 * logoCurve;
              final titleT = Curves.easeOutCubic.transform(_seg(t, 0.56, 0.78));
              final subT = Curves.easeOutCubic.transform(_seg(t, 0.64, 0.86));
              final sloganT = Curves.easeOutCubic.transform(
                _seg(t, 0.72, 0.94),
              );
              final skipT = (1 - _seg(t, 0.88, 1.0)).clamp(0.0, 1.0);
              return Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _LaunchPainter(t: t, palette: p),
                    ),
                  ),
                  Align(
                    alignment: const Alignment(0, -0.20),
                    child: ExcludeSemantics(
                      child: Opacity(
                        opacity: logoT,
                        child: Transform.translate(
                          offset: Offset(0, 18 * (1 - logoCurve)),
                          child: Transform.rotate(
                            angle: logoRot,
                            child: Transform.scale(
                              scale: logoScale,
                              child: Image.asset(
                                'assets/branding/logo_transparent.png',
                                width: logoSize,
                                height: logoSize,
                                fit: BoxFit.contain,
                                color: p.navy,
                                colorBlendMode: BlendMode.srcIn,
                                filterQuality: FilterQuality.high,
                              ),
                            ),
                          ),
                        ),
                      ),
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

/// 画暖光、Logo 落印后的扩散光弧和墨点，不再绘制旧版纸飞机/印章。
class _LaunchPainter extends CustomPainter {
  _LaunchPainter({required this.t, required this.palette});

  final double t;
  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.40);
    final p = palette;
    final logoSize = (size.shortestSide * 0.52).clamp(180.0, 250.0).toDouble();
    final markRadius = logoSize * 0.465;

    final glow = _seg(t, 0.0, 0.30);
    if (glow > 0) {
      final radius = 96 + 170 * Curves.easeOutCubic.transform(glow);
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

    // Logo 落定瞬间向外漾开的印章光弧。
    final ripple = _seg(t, 0.34, 0.92);
    if (ripple > 0) {
      final e = Curves.easeOutCubic.transform(ripple);
      final fade = 1 - ripple;
      canvas.drawCircle(
        c,
        markRadius + 2 + size.shortestSide * 0.22 * e,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 * fade + 0.5
          ..color = p.gold.withValues(alpha: 0.42 * fade),
      );
      canvas.drawCircle(
        c,
        markRadius + 16 + size.shortestSide * 0.15 * e,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = p.stampRed.withValues(alpha: 0.28 * fade),
      );
    }

    // 贴合金色邮戳的弧度高光。
    final glint = _seg(t, 0.40, 0.86);
    if (glint > 0) {
      final a = Curves.easeOutCubic.transform(glint);
      final radius = markRadius + 14 + 22 * a;
      final rect = Rect.fromCircle(center: c, radius: radius);
      final arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.0
        ..color = p.gold.withValues(alpha: 0.55 * (1 - glint));
      canvas.drawArc(
        rect,
        -math.pi * 0.85 + a * math.pi * 0.9,
        math.pi * 0.32,
        false,
        arc,
      );
      canvas.drawArc(
        rect,
        math.pi * 0.15 + a * math.pi * 0.9,
        math.pi * 0.24,
        false,
        arc,
      );
    }

    // 几颗慢慢散开的印泥小点。
    final spark = _seg(t, 0.42, 0.95);
    if (spark > 0) {
      final e = Curves.easeOutCubic.transform(spark);
      final alpha = math.sin(spark * math.pi) * 0.65;
      for (var i = 0; i < 4; i++) {
        final angle = -math.pi / 2 + (i - 1.5) * 0.55;
        final r = markRadius + 18 + 34 * e + 8 * math.sin(i * 2.1);
        final pos = c + Offset(math.cos(angle), math.sin(angle)) * r;
        canvas.drawCircle(
          pos,
          2.2 - i * 0.22,
          Paint()
            ..color = (i.isEven ? p.gold : p.stampRed).withValues(alpha: alpha),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LaunchPainter old) =>
      old.t != t || old.palette != palette;
}
