import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/colors.dart';

/// 「足迹地图」：抽象省份点亮图（非真实地图 SDK，纯自定义矢量多边形）。
/// 去过的省份点亮，未去过的只留淡轮廓。
class FootprintMapSheet extends StatelessWidget {
  const FootprintMapSheet({super.key, required this.state});

  final AppState state;

  static Future<void> show(BuildContext context, AppState state) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FootprintMapSheet(state: state),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final visited = state.provinces.toSet();
    final unmapped =
        visited.where((name) => !_provinces.containsKey(name)).toList();
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        decoration: BoxDecoration(
          color: p.paper,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: p.glassBorder),
          boxShadow: [
            BoxShadow(
              color: p.ink.withValues(alpha: .12),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('足迹地图', style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                Text(
                  '已点亮 ${visited.length} 省',
                  style: TextStyle(color: p.ink2, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '在一个省盖过章，它就会被点亮',
              style: TextStyle(color: p.ink3, fontSize: 12),
            ),
            const SizedBox(height: 16),
            AspectRatio(
              aspectRatio: 100 / 58,
              child: CustomPaint(
                painter: _ChinaPainter(
                  visited: visited,
                  paper: p.paper,
                  unvisitedFill: p.fill,
                  lit: p.warm,
                  ink: p.ink,
                  ink3: p.ink3,
                  hairline: p.hairline,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _dot(p.warm),
                const SizedBox(width: 6),
                Text('已点亮', style: TextStyle(color: p.ink2, fontSize: 12)),
                const SizedBox(width: 18),
                _dot(p.fill, border: p.hairline),
                const SizedBox(width: 6),
                Text('未去过', style: TextStyle(color: p.ink2, fontSize: 12)),
              ],
            ),
            if (visited.isNotEmpty) ...[
              const SizedBox(height: 16),
              if (unmapped.isNotEmpty) ...[
                Text(
                  '以下地区不在简化地图上：${unmapped.join('、')}',
                  style: TextStyle(color: p.ink3, fontSize: 12),
                ),
                const SizedBox(height: 8),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final name in state.provinces)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: p.warm.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: p.warm.withValues(alpha: .45),
                        ),
                      ),
                      child: Text(
                        name,
                        style: TextStyle(
                          color: p.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dot(Color color, {Color? border}) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: border == null ? null : Border.all(color: border),
      ),
    );
  }
}

class _ChinaPainter extends CustomPainter {
  const _ChinaPainter({
    required this.visited,
    required this.paper,
    required this.unvisitedFill,
    required this.lit,
    required this.ink,
    required this.ink3,
    required this.hairline,
  });

  final Set<String> visited;
  final Color paper;
  final Color unvisitedFill;
  final Color lit;
  final Color ink;
  final Color ink3;
  final Color hairline;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 100;
    final sy = size.height / 58;

    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final e in _provinces.entries) {
      final path = _path(e.value, sx, sy);
      final isLit = visited.contains(e.key);
      canvas.drawPath(
        path,
        fill..color = isLit ? lit : unvisitedFill,
      );
      canvas.drawPath(
        path,
        stroke..color = isLit ? ink.withValues(alpha: .55) : hairline,
      );
    }

    // 省份名：点亮的用墨色加粗，未去过的用淡墨。
    for (final e in _provinces.entries) {
      final isLit = visited.contains(e.key);
      final center = _centroid(e.value);
      final tp = TextPainter(
        text: TextSpan(
          text: e.key,
          style: TextStyle(
            color: isLit ? ink : ink3,
            fontSize: isLit ? 8.2 : 7.4,
            fontWeight: isLit ? FontWeight.w700 : FontWeight.w400,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          center.dx * sx - tp.width / 2,
          center.dy * sy - tp.height / 2,
        ),
      );
    }
  }

  Path _path(List<Offset> pts, double sx, double sy) {
    final path = Path()..moveTo(pts.first.dx * sx, pts.first.dy * sy);
    for (final pt in pts.skip(1)) {
      path.lineTo(pt.dx * sx, pt.dy * sy);
    }
    return path..close();
  }

  Offset _centroid(List<Offset> pts) {
    var x = 0.0, y = 0.0;
    for (final pt in pts) {
      x += pt.dx;
      y += pt.dy;
    }
    return Offset(x / pts.length, y / pts.length);
  }

  @override
  bool shouldRepaint(covariant _ChinaPainter old) =>
      old.visited.length != visited.length ||
      old.ink != ink ||
      old.lit != lit;
}

/// 简化版省级区域多边形（100×58 坐标，抽象示意，非精确测绘）。
const Map<String, List<Offset>> _provinces = {
  '新疆': [
    Offset(2, 14), Offset(6, 11), Offset(12, 10), Offset(18, 9),
    Offset(20, 13), Offset(22, 17), Offset(23, 22), Offset(21, 26),
    Offset(17, 28), Offset(13, 30), Offset(9, 32), Offset(5, 34),
    Offset(3, 30), Offset(2, 24), Offset(1, 19),
  ],
  '西藏': [
    Offset(9, 32), Offset(13, 30), Offset(17, 28), Offset(22, 27),
    Offset(26, 31), Offset(28, 35), Offset(26, 40), Offset(23, 44),
    Offset(19, 46), Offset(15, 48), Offset(11, 47), Offset(7, 44),
    Offset(6, 39), Offset(6, 35),
  ],
  '青海': [
    Offset(18, 27), Offset(22, 26), Offset(26, 24), Offset(30, 25),
    Offset(32, 29), Offset(30, 33), Offset(26, 35), Offset(22, 34),
    Offset(18, 31),
  ],
  '甘肃': [
    Offset(28, 20), Offset(32, 18), Offset(38, 16), Offset(41, 20),
    Offset(42, 24), Offset(40, 28), Offset(36, 28), Offset(32, 27),
    Offset(30, 24), Offset(28, 22),
  ],
  '内蒙古': [
    Offset(40, 8), Offset(50, 6), Offset(60, 5), Offset(70, 6),
    Offset(78, 8), Offset(80, 12), Offset(74, 14), Offset(66, 16),
    Offset(58, 16), Offset(50, 15), Offset(43, 14),
  ],
  '宁夏': [
    Offset(40, 20), Offset(42, 20), Offset(42, 23), Offset(40, 23),
  ],
  '陕西': [
    Offset(40, 22), Offset(44, 22), Offset(48, 24), Offset(50, 28),
    Offset(48, 32), Offset(44, 32), Offset(40, 30), Offset(38, 26),
  ],
  '山西': [
    Offset(48, 18), Offset(54, 18), Offset(56, 22), Offset(56, 26),
    Offset(52, 28), Offset(48, 26),
  ],
  '河北': [
    Offset(50, 14), Offset(56, 12), Offset(60, 14), Offset(58, 18),
    Offset(54, 20), Offset(50, 18),
  ],
  '北京': [
    Offset(52, 15), Offset(54, 15), Offset(54, 17), Offset(52, 17),
  ],
  '天津': [
    Offset(56, 17), Offset(58, 17), Offset(58, 18), Offset(56, 18),
  ],
  '辽宁': [
    Offset(70, 10), Offset(78, 10), Offset(80, 14), Offset(78, 18),
    Offset(74, 18), Offset(70, 16), Offset(68, 13),
  ],
  '吉林': [
    Offset(76, 4), Offset(86, 4), Offset(90, 8), Offset(86, 12),
    Offset(80, 12), Offset(76, 9),
  ],
  '黑龙江': [
    Offset(74, 2), Offset(84, 2), Offset(92, 5), Offset(94, 9),
    Offset(88, 10), Offset(82, 9), Offset(76, 6),
  ],
  '山东': [
    Offset(58, 20), Offset(64, 18), Offset(68, 20), Offset(70, 24),
    Offset(66, 26), Offset(62, 24), Offset(58, 22),
  ],
  '河南': [
    Offset(48, 28), Offset(54, 28), Offset(58, 30), Offset(56, 34),
    Offset(52, 34), Offset(48, 32),
  ],
  '江苏': [
    Offset(60, 28), Offset(66, 28), Offset(68, 32), Offset(64, 34),
    Offset(60, 32),
  ],
  '上海': [
    Offset(66, 31), Offset(68, 31), Offset(68, 32), Offset(66, 32),
  ],
  '安徽': [
    Offset(56, 30), Offset(60, 30), Offset(62, 34), Offset(58, 36),
    Offset(54, 34),
  ],
  '浙江': [
    Offset(64, 32), Offset(68, 32), Offset(70, 36), Offset(66, 38),
    Offset(62, 36),
  ],
  '江西': [
    Offset(56, 36), Offset(62, 36), Offset(64, 40), Offset(58, 42),
    Offset(54, 38),
  ],
  '福建': [
    Offset(62, 38), Offset(68, 38), Offset(70, 42), Offset(66, 46),
    Offset(62, 44),
  ],
  '湖北': [
    Offset(48, 32), Offset(54, 32), Offset(56, 36), Offset(52, 38),
    Offset(48, 36),
  ],
  '湖南': [
    Offset(50, 38), Offset(56, 38), Offset(58, 42), Offset(54, 44),
    Offset(50, 42),
  ],
  '广东': [
    Offset(54, 44), Offset(60, 44), Offset(62, 48), Offset(58, 50),
    Offset(54, 48),
  ],
  '广西': [
    Offset(46, 44), Offset(54, 44), Offset(54, 48), Offset(50, 52),
    Offset(46, 50),
  ],
  '海南': [
    Offset(52, 54), Offset(56, 54), Offset(56, 56), Offset(52, 56),
  ],
  '重庆': [
    Offset(42, 34), Offset(46, 34), Offset(46, 38), Offset(42, 38),
  ],
  '四川': [
    Offset(32, 34), Offset(42, 34), Offset(44, 40), Offset(40, 44),
    Offset(34, 44), Offset(30, 40),
  ],
  '贵州': [
    Offset(42, 40), Offset(48, 40), Offset(50, 44), Offset(44, 46),
    Offset(40, 44),
  ],
  '云南': [
    Offset(34, 44), Offset(42, 44), Offset(44, 48), Offset(40, 52),
    Offset(34, 52), Offset(30, 50), Offset(30, 46),
  ],
};
