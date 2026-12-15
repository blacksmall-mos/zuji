import 'package:flutter/material.dart';

/// 设计 token。
/// 页面是偏冷的灰纸，卡片是近白的内页；烫金只出现在护照封面上。
/// 界面强调色用墨蓝，印章用朱砂，避免整屏暖金。
@immutable
class AppPalette {
  const AppPalette({
    required this.paper,
    required this.paper2,
    required this.paper3,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.navy,
    required this.navy2,
    required this.gold,
    required this.goldText,
    required this.warm,
    required this.amber,
    required this.blue,
    required this.stampRed,
    required this.hairline,
    required this.fill,
    required this.glassFill,
    required this.glassFillStrong,
    required this.glassBorder,
    required this.glassHighlight,
    required this.brandGrad,
  });

  final Color paper;
  final Color paper2;
  final Color paper3;
  final Color ink;
  final Color ink2;
  final Color ink3;
  final Color navy;
  final Color navy2;
  final Color gold;
  final Color goldText;

  /// 暖琥珀：只用于进度、点亮和星标，不铺满整页。
  final Color warm;
  final Color amber;
  final Color blue;
  final Color stampRed;
  final Color hairline;
  final Color fill;
  final Color glassFill;
  final Color glassFillStrong;
  final Color glassBorder;
  final Color glassHighlight;
  final LinearGradient brandGrad;

  static const light = AppPalette(
    paper: Color(0xFFE4E1D8),
    paper2: Color(0xFFF6F4EF),
    paper3: Color(0xFFD5D1C6),
    ink: Color(0xFF1C1B18),
    ink2: Color(0xFF5C5952),
    ink3: Color(0xFF5B574F),
    navy: Color(0xFF1B3144),
    navy2: Color(0xFF122433),
    gold: Color(0xFFC4A15A),
    goldText: Color(0xFFE4C98A),
    warm: Color(0xFF8E5E18),
    amber: Color(0xFF1B3144),
    blue: Color(0xFF2C536E),
    stampRed: Color(0xFF8E3428),
    hairline: Color(0x241C1B18),
    fill: Color(0x141B3144),
    glassFill: Color(0xFFF6F4EF),
    glassFillStrong: Color(0xFFF8F7F3),
    glassBorder: Color(0x241C1B18),
    glassHighlight: Color(0x00FFFFFF),
    brandGrad: LinearGradient(
      colors: [Color(0xFF1C1B18), Color(0xFF1C1B18)],
    ),
  );

  static const dark = AppPalette(
    paper: Color(0xFF121411),
    paper2: Color(0xFF1C1F1B),
    paper3: Color(0xFF2A2E28),
    ink: Color(0xFFE6E3DA),
    ink2: Color(0xFFB7B3A8),
    ink3: Color(0xFFC4BFB4),
    navy: Color(0xFF8FB0C4),
    navy2: Color(0xFF6E92A8),
    gold: Color(0xFFC4A15A),
    goldText: Color(0xFFE4C98A),
    warm: Color(0xFFE0B15A),
    amber: Color(0xFFD5D0C4),
    blue: Color(0xFF8FB0C4),
    stampRed: Color(0xFFE07A68),
    hairline: Color(0x2EE6E3DA),
    fill: Color(0x24D5D0C4),
    glassFill: Color(0xFF1C1F1B),
    glassFillStrong: Color(0xFF232722),
    glassBorder: Color(0x2EE6E3DA),
    glassHighlight: Color(0x00FFFFFF),
    brandGrad: LinearGradient(
      colors: [Color(0xFFE6E3DA), Color(0xFFE6E3DA)],
    ),
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
