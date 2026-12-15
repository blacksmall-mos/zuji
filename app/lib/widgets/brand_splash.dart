import 'package:flutter/material.dart';

import '../theme/colors.dart';
import '../theme/fonts.dart';

/// 启动首帧：品牌纸面 + 印章标识 + 书名，替代转圈加载。
class BrandSplash extends StatelessWidget {
  const BrandSplash({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOut,
            builder: (context, v, child) => Opacity(
              opacity: v,
              child: Transform.translate(
                offset: Offset(0, 12 * (1 - v)),
                child: child,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: p.stampRed, width: 2.4),
                  ),
                  child: Icon(
                    Icons.explore_outlined,
                    color: p.stampRed,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  '足迹',
                  style: AppFonts.title(p.ink, size: 32, spacing: 6),
                ),
                const SizedBox(height: 4),
                Text(
                  '云游集章册',
                  style: AppFonts.title(p.ink2, size: 14, spacing: 3),
                ),
                const SizedBox(height: 18),
                Text(
                  '步履赴云川，帧里藏山河',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: p.ink3,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
