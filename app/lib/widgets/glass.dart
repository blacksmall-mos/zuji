import 'package:flutter/material.dart';

import '../theme/colors.dart';

/// 玻璃质感卡片：半透明填充 + 高光描边 + 柔和投影。
/// 按苹果设计规范，真模糊只用于悬浮层；内容卡片用半透明填充保证正文清晰。
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 18,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: p.glassFill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.glassBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: p.ink.withValues(alpha: .05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: p.ink.withValues(alpha: .06),
            blurRadius: 0,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: child,
      ),
    );
    if (onTap == null && onLongPress == null) return card;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: card,
    );
  }
}

/// 轻量 toast：底部悬浮，自动消失。
void showAppToast(BuildContext context, String message) {
  final p = AppPalette.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: p.paper, fontWeight: FontWeight.w600),
        ),
        duration: const Duration(milliseconds: 2200),
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
      ),
    );
}
