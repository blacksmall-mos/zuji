import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/seed.dart';
import '../models/models.dart';
import '../theme/colors.dart';
import '../theme/fonts.dart';

/// 护照封面：封面渐变色 + 烫金内框 + 徽记 + 标题。
/// 点击封面（而非单独按钮）即可换色，不影响护照美观。
class CoverWidget extends StatelessWidget {
  const CoverWidget({
    super.key,
    required this.color,
    required this.goldText,
    required this.cityCount,
    required this.provinceCount,
    required this.badgeCount,
    this.coverImagePath,
    this.coverEmblemPath,
    this.onTap,
  });

  final CoverColor color;
  final Color goldText;
  final int cityCount;
  final int provinceCount;
  final int badgeCount;
  final String? coverImagePath;
  final String? coverEmblemPath;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: '翻开护照内页',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 280,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: color.lo.withValues(alpha: .38),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Stack(
              children: [
                if (coverImagePath != null)
                  Positioned.fill(
                    child: Image.file(
                      File(coverImagePath!),
                      cacheWidth: 900,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [color.hi, color.mid, color.lo],
                        ),
                      ),
                    ),
                  ),
                if (coverImagePath != null)
                  Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: .28),
                    ),
                  ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: goldText.withValues(alpha: .5),
                          width: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
                const Positioned.fill(
                  child: CustomPaint(painter: _LeatherGrain()),
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 18,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withValues(alpha: .28),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: const Alignment(-0.6, -1),
                        end: const Alignment(1, 0.8),
                        colors: [
                          Colors.white.withValues(alpha: .16),
                          Colors.transparent,
                          Colors.black.withValues(alpha: .08),
                        ],
                      ),
                    ),
                  ),
                ),
                ..._corners(goldText),
                Positioned(
                  right: 16,
                  bottom: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .22),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: goldText.withValues(alpha: .45),
                      ),
                    ),
                    child: Text(
                      '翻开内页',
                      style: TextStyle(
                        color: goldText,
                        fontSize: 11,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 64,
                          height: 64,
                          child: CoverEmblem(
                            color: goldText,
                            path: coverEmblemPath,
                            size: 64,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '云游集章册',
                          style: AppFonts.title(goldText, size: 28, spacing: 4),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'YÚNYÓU · STAMP JOURNAL',
                          style: TextStyle(
                            color: goldText.withValues(alpha: .8),
                            fontSize: 10,
                            letterSpacing: 2.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          width: 88,
                          height: 1,
                          color: goldText.withValues(alpha: .45),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _stat('已集', cityCount, '城'),
                            _sep(),
                            _stat('点亮', provinceCount, '省'),
                            _sep(),
                            _stat('徽章', badgeCount, '枚'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _corners(Color gold) {
    return [
      Positioned(
        left: 18,
        top: 18,
        child: CustomPaint(
          size: const Size(14, 14),
          painter: _CornerMark(gold, Alignment.topLeft),
        ),
      ),
      Positioned(
        right: 18,
        top: 18,
        child: CustomPaint(
          size: const Size(14, 14),
          painter: _CornerMark(gold, Alignment.topRight),
        ),
      ),
      Positioned(
        left: 18,
        bottom: 18,
        child: CustomPaint(
          size: const Size(14, 14),
          painter: _CornerMark(gold, Alignment.bottomLeft),
        ),
      ),
      Positioned(
        right: 18,
        bottom: 44,
        child: CustomPaint(
          size: const Size(14, 14),
          painter: _CornerMark(gold, Alignment.bottomRight),
        ),
      ),
    ];
  }

  Widget _stat(String label, int value, String unit) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$value',
                style: TextStyle(
                  color: goldText,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const WidgetSpan(child: SizedBox(width: 3)),
              TextSpan(
                text: unit,
                style: TextStyle(
                  color: goldText.withValues(alpha: .78),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: goldText.withValues(alpha: .68),
            fontSize: 11,
            letterSpacing: 2,
          ),
        ),
      ],
    );
  }

  Widget _sep() {
    return Container(
      width: 1,
      height: 26,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      color: goldText.withValues(alpha: .3),
    );
  }
}

class _LeatherGrain extends CustomPainter {
  const _LeatherGrain();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..strokeCap = StrokeCap.round;
    final rnd = math.Random(4);
    for (var i = 0; i < 80; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      paint
        ..color = Colors.black.withValues(
          alpha: 0.035 + rnd.nextDouble() * 0.04,
        )
        ..strokeWidth = 0.6;
      canvas.drawLine(Offset(x, y), Offset(x + 8, y + 1.2), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _LeatherGrain old) => false;
}

class _CornerMark extends CustomPainter {
  const _CornerMark(this.color, this.align);

  final Color color;
  final Alignment align;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: .75)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final left = align.x < 0;
    final top = align.y < 0;
    final path = Path();
    if (top && left) {
      path
        ..moveTo(0, size.height)
        ..lineTo(0, 0)
        ..lineTo(size.width, 0);
    } else if (top && !left) {
      path
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, size.height);
    } else if (!top && left) {
      path
        ..moveTo(0, 0)
        ..lineTo(0, size.height)
        ..lineTo(size.width, size.height);
    } else {
      path
        ..moveTo(0, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, 0);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CornerMark old) => old.color != color;
}

/// 护照封面上的集章册图标：默认使用品牌邮戳 Logo（随封面烫金色），
/// 也可以换成用户自选的圆形图片。
class CoverEmblem extends StatelessWidget {
  const CoverEmblem({
    super.key,
    required this.color,
    this.path,
    this.size = 64,
  });

  final Color color;
  final String? path;
  final double size;

  @override
  Widget build(BuildContext context) {
    final custom = path;
    if (custom != null && custom.isNotEmpty) {
      return Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: color.withValues(alpha: .55), width: 1.2),
        ),
        child: ClipOval(
          child: Image.file(
            File(custom),
            cacheWidth: (size * 3).round(),
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _brandLogo(),
          ),
        ),
      );
    }
    return _brandLogo();
  }

  Widget _brandLogo() {
    return Image.asset(
      'assets/branding/logo_transparent.png',
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: color,
      colorBlendMode: BlendMode.srcIn,
      filterQuality: FilterQuality.high,
      semanticLabel: '云游集章册图标',
    );
  }
}

/// 封面选色底部弹层。
class CoverColorSheet extends StatelessWidget {
  const CoverColorSheet({
    super.key,
    required this.current,
    required this.onSelected,
    this.hasImage = false,
    this.onPickImage,
    this.onResetImage,
    this.emblemPath,
    this.hasEmblem = false,
    this.onPickEmblem,
    this.onResetEmblem,
  });

  final CoverColor current;
  final ValueChanged<CoverColor> onSelected;
  final bool hasImage;
  final VoidCallback? onPickImage;
  final VoidCallback? onResetImage;
  final String? emblemPath;
  final bool hasEmblem;
  final VoidCallback? onPickEmblem;
  final VoidCallback? onResetEmblem;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.paper2,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: p.ink.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('护照封面与图标', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.35,
                children: [
                  for (final c in Seed.coverColors) _swatch(context, c),
                ],
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onPickImage,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: Text(hasImage ? '更换封面图片' : '从相册选图作为封面'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.ink,
                  side: BorderSide(color: p.hairline),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              if (hasImage) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: onResetImage,
                  icon: const Icon(Icons.format_color_reset_outlined, size: 18),
                  label: const Text('恢复纯色封面'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.ink2,
                    side: BorderSide(color: p.hairline),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  CoverEmblem(color: p.navy, path: emblemPath, size: 54),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '集章册图标',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hasEmblem
                              ? '已使用自定义图标，可随时更换或恢复默认'
                              : '默认使用品牌邮戳图标，也可以从相册换一张',
                          style: TextStyle(
                            color: p.ink2,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onPickEmblem,
                icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
                label: Text(hasEmblem ? '更换集章册图标' : '自定义集章册图标'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.ink,
                  side: BorderSide(color: p.hairline),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              if (hasEmblem) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: onResetEmblem,
                  icon: const Icon(Icons.restart_alt, size: 18),
                  label: const Text('恢复默认图标'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: p.ink2,
                    side: BorderSide(color: p.hairline),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _swatch(BuildContext context, CoverColor c) {
    final p = AppPalette.of(context);
    final selected = c.id == current.id;
    return GestureDetector(
      onTap: () => onSelected(c),
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [c.hi, c.lo],
                ),
                border: Border.all(
                  color: selected ? p.amber : p.hairline,
                  width: selected ? 2 : 1,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(height: 6),
          Text(c.name, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
