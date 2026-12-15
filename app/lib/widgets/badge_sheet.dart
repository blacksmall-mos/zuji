import 'package:flutter/material.dart';

import '../data/seed.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import 'glass.dart';

/// 「成就徽章」弹层：展示全部主题徽章及解锁进度。
class BadgeSheet extends StatelessWidget {
  const BadgeSheet({super.key, required this.state});

  final AppState state;

  static Future<void> show(BuildContext context, AppState state) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BadgeSheet(state: state),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final unlocked = state.badgeCount;
    final total = Seed.badges.length;
    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (ctx, controller) => Container(
        decoration: BoxDecoration(
          color: p.paper2,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.ink3.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('成就徽章', style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                Text(
                  '已点亮 $unlocked / $total',
                  style: TextStyle(color: p.ink2, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '每走过一段路，护照上就多一枚主题徽章。',
              style: TextStyle(color: p.ink2, fontSize: 13),
            ),
            const SizedBox(height: 16),
            for (final b in Seed.badges) _badgeCard(context, p, b),
          ],
        ),
      ),
    );
  }

  Widget _badgeCard(BuildContext context, AppPalette p, TravelBadge b) {
    final progress = state.badgeProgress(b);
    final done = progress >= b.target;
    final ratio = (progress / b.target).clamp(0.0, 1.0).toDouble();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            _pulseIfNew(context, done, p, b.icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        b.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(width: 8),
                      if (done)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: p.amber,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '已点亮',
                            style: TextStyle(
                              color: p.paper,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    b.desc,
                    style: TextStyle(color: p.ink2, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 5,
                            backgroundColor: p.fill,
                            color: p.amber,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$progress / ${b.target}',
                        style: TextStyle(color: p.ink3, fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 已点亮徽章缓慢呼吸（遵守系统「减弱动态效果」）。
Widget _pulseIfNew(
  BuildContext context,
  bool done,
  AppPalette p,
  IconData icon,
) {
  final badge = Container(
    width: 52,
    height: 52,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: done ? p.amber.withValues(alpha: .16) : p.fill,
      border: Border.all(
        color: done ? p.amber : p.hairline,
        width: done ? 2 : 1,
      ),
      boxShadow: done
          ? [
              BoxShadow(
                color: p.amber.withValues(alpha: .22),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            ]
          : null,
    ),
    child: Icon(icon, color: done ? p.amber : p.ink3, size: 26),
  );
  if (!done) return badge;
  return _Breathing(child: badge);
}

class _Breathing extends StatefulWidget {
  const _Breathing({required this.child});

  final Widget child;

  @override
  State<_Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<_Breathing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return ScaleTransition(
      scale: Tween<double>(begin: .96, end: 1.06).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      ),
      child: widget.child,
    );
  }
}
