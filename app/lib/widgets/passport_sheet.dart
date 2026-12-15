import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/seed.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import '../theme/fonts.dart';
import 'cover.dart';
import 'paper_texture.dart';
import 'stamp.dart';

/// 翻开护照：封面绕左侧书脊转到内页，而不是从底部滑出。
class PassportSheet {
  const PassportSheet._();

  static Future<bool?> show(
    BuildContext context,
    AppState state, {
    VoidCallback? onEditCover,
  }) {
    return Navigator.of(context)
        .push<bool>(_PassportFlipRoute(state: state, onEditCover: onEditCover));
  }
}

class _PassportFlipRoute extends PageRoute<bool> {
  _PassportFlipRoute({required this.state, this.onEditCover});

  final AppState state;
  final VoidCallback? onEditCover;

  @override
  bool get opaque => false;

  @override
  Color get barrierColor => Colors.black.withValues(alpha: .46);

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => '合上护照';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 780);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 560);

  @override
  bool get maintainState => true;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _PassportBook(
      state: state,
      animation: animation,
      onEditCover: onEditCover,
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return child;
  }
}

class _PassportBook extends StatelessWidget {
  const _PassportBook({
    required this.state,
    required this.animation,
    this.onEditCover,
  });

  final AppState state;
  final Animation<double> animation;
  final VoidCallback? onEditCover;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeInOutCubic,
    );
    final height = MediaQuery.sizeOf(context).height * 0.78;
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
          child: Center(
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: _BookFlip(
                animation: curved,
                front: _CoverFace(state: state),
                back: _Interior(state: state, onEditCover: onEditCover),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookFlip extends StatelessWidget {
  const _BookFlip({
    required this.animation,
    required this.front,
    required this.back,
  });

  final Animation<double> animation;
  final Widget front;
  final Widget back;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final v = animation.value.clamp(0.0, 1.0);
        final isFront = v < 0.5;
        // 前半页绕书脊掀起，过了 90° 换成内页并反向转正，避免背面镜像。
        final angle =
            v * math.pi * (isFront ? 1 : -1) + (isFront ? 0 : math.pi);
        final shadow = math.sin(v * math.pi);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18 + 0.22 * shadow),
                blurRadius: 18 + 16 * shadow,
                offset: Offset(8 * shadow, 12),
              ),
            ],
          ),
          child: Transform(
            alignment: Alignment.centerLeft,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0014)
              ..rotateY(angle),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  isFront ? front : back,
                  if (shadow > 0.04)
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 28,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.28 * shadow),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CoverFace extends StatelessWidget {
  const _CoverFace({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final p = AppPalette.of(context);
    final color = state.coverColor;
    final image = state.coverImagePath;
    return Semantics(
      label: '护照封面',
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (image != null)
            Image.file(File(image), cacheWidth: 900, fit: BoxFit.cover)
          else
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color.hi, color.mid, color.lo],
                ),
              ),
            ),
          if (image != null)
            ColoredBox(color: Colors.black.withValues(alpha: .28)),
          Padding(
            padding: const EdgeInsets.all(14),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.goldText.withValues(alpha: .5)),
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 64,
                  height: 64,
                  child: CoverEmblem(
                    color: p.goldText,
                    path: state.coverEmblemPath,
                    size: 64,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '云游集章册',
                  style: AppFonts.title(p.goldText, size: 30, spacing: 4),
                ),
                const SizedBox(height: 8),
                Text(
                  'YÚNYÓU · STAMP JOURNAL',
                  style: TextStyle(
                    color: p.goldText.withValues(alpha: .8),
                    fontSize: 11,
                    letterSpacing: 2.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Interior extends StatelessWidget {
  const _Interior({required this.state, this.onEditCover});

  final AppState state;
  final VoidCallback? onEditCover;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => _content(context),
    );
  }

  Widget _content(BuildContext context) {
    final p = AppPalette.of(context);
    return ColoredBox(
      color: p.paper2,
      child: Stack(
        children: [
          const PaperTexture(seed: 3),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '私人护照 · 内页',
                        style: TextStyle(
                          color: p.ink2,
                          fontSize: 12,
                          letterSpacing: 2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Semantics(
                      button: true,
                      label: '合上护照',
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: p.ink,
                          minimumSize: const Size(48, 44),
                        ),
                        child: const Text('合上'),
                      ),
                    ),
                  ],
                ),
                Text(
                  '云游集章册',
                  style: AppFonts.title(p.ink, size: 28, spacing: 2),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _infoGrid(context, p),
                      const SizedBox(height: 20),
                      Text(
                        '收录的章',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      if (state.stamps.isEmpty)
                        Text('内页还空着。', style: TextStyle(color: p.ink2))
                      else
                        Column(
                          children: [for (final s in state.stamps) _seal(p, s)],
                        ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: () => Navigator.pop(context, true),
                          icon: const Icon(Icons.add),
                          label: const Text('去盖一枚新章'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoGrid(BuildContext context, AppPalette p) {
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _WavePainter(p.ink.withValues(alpha: .08)),
          ),
        ),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 2.4,
          children: [
            _infoCell(p, label: '持有人', value: state.name, leading: _avatar(p)),
            _infoCell(
              p,
              label: '封面与图标',
              value: state.coverImagePath != null
                  ? '自选封面'
                  : state.coverColor.name,
              trailing: Icon(Icons.edit_outlined, size: 15, color: p.ink3),
              semanticsLabel: '更换封面与图标',
              onTap: onEditCover,
            ),
            _infoCell(p, label: '签发', value: Seed.issuedAt),
            _infoCell(p, label: '已集', value: '${state.cityCount} 城'),
          ],
        ),
      ],
    );
  }

  Widget _infoCell(
    AppPalette p, {
    required String label,
    required String value,
    Widget? leading,
    Widget? trailing,
    VoidCallback? onTap,
    String? semanticsLabel,
  }) {
    final cell = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: p.paper.withValues(alpha: .55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.hairline),
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading, const SizedBox(width: 8)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(label, style: TextStyle(color: p.ink2, fontSize: 12)),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
    if (onTap == null) return cell;
    return Semantics(
      button: true,
      label: semanticsLabel,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: cell,
      ),
    );
  }

  Widget _avatar(AppPalette p) {
    final path = state.avatarPath;
    if (path != null && path.isNotEmpty) {
      return CircleAvatar(
        radius: 16,
        backgroundColor: p.fill,
        backgroundImage: ResizeImage(FileImage(File(path)), width: 96),
      );
    }
    return CircleAvatar(
      radius: 16,
      backgroundColor: p.fill,
      child: Text(
        '足',
        style: TextStyle(
          color: p.ink,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _seal(AppPalette p, Stamp s) {
    final ym =
        '${s.year}.${s.month.toString().padLeft(2, '0')}.${s.day.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CustomPaint(
        painter: _DashedRectPainter(p.ink.withValues(alpha: .28)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              StampView(stamp: s, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.city,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ym,
                      style: TextStyle(
                        color: p.ink2,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  const _WavePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (var row = 0; row < 6; row++) {
      final path = Path();
      final y = 8.0 + row * 18;
      path.moveTo(0, y);
      for (var x = 0.0; x <= size.width; x += 12) {
        path.quadraticBezierTo(x + 3, y - 3, x + 6, y);
        path.quadraticBezierTo(x + 9, y + 3, x + 12, y);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) => old.color != color;
}

class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(10),
    );
    final path = Path()..addRRect(r);
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 5, metric.length)),
          paint,
        );
        d += 8;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter old) => old.color != color;
}
