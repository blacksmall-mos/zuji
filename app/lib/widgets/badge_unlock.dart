import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../theme/colors.dart';

/// 新徽章点亮：短暂亮出徽章名称，不用自己去个人页翻。
class BadgeUnlockOverlay {
  static Future<void> show(
    BuildContext context,
    List<TravelBadge> badges,
  ) {
    if (badges.isEmpty) return Future<void>.value();
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '关闭徽章点亮',
      barrierColor: Colors.black.withValues(alpha: .45),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => _BadgeUnlockView(badges: badges),
    );
  }
}

class _BadgeUnlockView extends StatefulWidget {
  const _BadgeUnlockView({required this.badges});

  final List<TravelBadge> badges;

  @override
  State<_BadgeUnlockView> createState() => _BadgeUnlockViewState();
}

class _BadgeUnlockViewState extends State<_BadgeUnlockView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    HapticFeedback.mediumImpact();
    _timer = Timer(const Duration(milliseconds: 2400), () {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    final scale = Tween<double>(begin: .84, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    return FadeTransition(
      opacity: fade,
      child: ScaleTransition(
        scale: scale,
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                constraints: const BoxConstraints(maxWidth: 340),
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
                decoration: BoxDecoration(
                  color: p.paper2,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: p.warm.withValues(alpha: .35)),
                  boxShadow: [
                    BoxShadow(
                      color: p.warm.withValues(alpha: .28),
                      blurRadius: 28,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '徽章点亮',
                      style: TextStyle(
                        color: p.warm,
                        fontSize: 12,
                        letterSpacing: 3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final b in widget.badges) ...[
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.warm.withValues(alpha: .14),
                          border: Border.all(
                            color: p.warm.withValues(alpha: .55),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(b.icon, color: p.warm, size: 32),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        b.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        b.desc,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.ink2, fontSize: 12),
                      ),
                      if (b != widget.badges.last) const SizedBox(height: 16),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
