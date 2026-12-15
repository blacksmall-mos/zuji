import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';
import '../theme/colors.dart';
import '../theme/fonts.dart';
import 'stamp.dart';

/// 盖章成功后的落章：印章从高处按下，印泥散开，再收入护照。
class StampCeremony {
  static Future<void> show(
    BuildContext context,
    Stamp stamp, {
    int visit = 1,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '关闭落章',
      barrierColor: Colors.black.withValues(alpha: .46),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, _, _) => _Ceremony(stamp: stamp, visit: visit),
      transitionBuilder: (context, anim, _, child) =>
          FadeTransition(opacity: anim, child: child),
    );
  }
}

class _Ceremony extends StatefulWidget {
  const _Ceremony({required this.stamp, this.visit = 1});

  final Stamp stamp;
  final int visit;

  @override
  State<_Ceremony> createState() => _CeremonyState();
}

class _CeremonyState extends State<_Ceremony>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
  );
  Timer? _close;

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      HapticFeedback.mediumImpact();
    });
    _close = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  void dispose() {
    _close?.cancel();
    _c.dispose();
    super.dispose();
  }

  double _press(double v) {
    if (v <= 0) return 1.28;
    if (v >= 1) return 1;
    final eased = Curves.easeOutCubic.transform(v);
    final bounce = math.sin(v * math.pi) * 0.05;
    return (1.28 - 0.28 * eased - bounce).clamp(0.92, 1.32);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final stamp = widget.stamp;
    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        onTap: () => Navigator.of(context).maybePop(),
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) {
              final v = _c.value;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.scale(
                          scale: 0.55 + 0.7 * v,
                          child: Opacity(
                            opacity: ((1 - v) * 0.85).clamp(0.0, 1.0),
                            child: Container(
                              width: 180,
                              height: 180,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: p.stampRed, width: 2),
                              ),
                            ),
                          ),
                        ),
                        Opacity(
                          opacity: v.clamp(0.0, 1.0),
                          child: Transform.translate(
                            offset: Offset(0, -28 * (1 - v)),
                            child: Transform.rotate(
                              angle: stamp.rot * math.pi / 180 * (1 - v) * 0.35,
                              child: Transform.scale(
                                scale: _press(v),
                                child: StampView(stamp: stamp, size: 168),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Opacity(
                    opacity: Curves.easeOut.transform(v).clamp(0.0, 1.0),
                    child: Text(
                      stamp.city,
                      style: AppFonts.title(Colors.white, size: 32, spacing: 4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Opacity(
                    opacity: (v * 1.4 - 0.3).clamp(0.0, 1.0),
                    child: Text(
                      widget.visit > 1 ? '第 ${widget.visit} 次来到这里' : '已收入护照',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        letterSpacing: 3,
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
