import 'package:flutter/material.dart';

import 'colors.dart';
import 'fonts.dart';

/// 构建「足迹」的亮/暗 ThemeData。
///
/// 大标题用内嵌的霞鹜文楷，正文沿用系统字体。
class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final p = brightness == Brightness.dark ? AppPalette.dark : AppPalette.light;

    final onPrimary =
        brightness == Brightness.dark ? const Color(0xFF121411) : Colors.white;
    final colorScheme = ColorScheme.fromSeed(
      seedColor: p.navy,
      brightness: brightness,
    ).copyWith(
      surface: p.paper,
      onSurface: p.ink,
      primary: p.navy,
      onPrimary: onPrimary,
      secondary: p.stampRed,
      onSecondary: Colors.white,
      error: p.stampRed,
      surfaceTint: Colors.transparent,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.paper,
    );

    final textTheme = base.textTheme
        .apply(bodyColor: p.ink, displayColor: p.ink)
        .copyWith(
          displayLarge: base.textTheme.displayLarge?.copyWith(
            fontFamily: AppFonts.display,
            color: p.ink,
            fontWeight: FontWeight.w400,
            fontSize: 34,
            letterSpacing: 2,
            height: 1.15,
          ),
          headlineLarge: base.textTheme.headlineLarge?.copyWith(
            fontFamily: AppFonts.display,
            color: p.ink,
            fontWeight: FontWeight.w400,
            height: 1.2,
          ),
          headlineMedium: base.textTheme.headlineMedium?.copyWith(
            color: p.ink,
            fontWeight: FontWeight.w700,
          ),
          titleLarge: base.textTheme.titleLarge
              ?.copyWith(color: p.ink, fontWeight: FontWeight.w700),
          titleMedium: base.textTheme.titleMedium
              ?.copyWith(color: p.ink, fontWeight: FontWeight.w600),
          bodyLarge: base.textTheme.bodyLarge?.copyWith(color: p.ink),
          bodyMedium: base.textTheme.bodyMedium?.copyWith(color: p.ink2),
          bodySmall: base.textTheme.bodySmall?.copyWith(color: p.ink2),
          labelLarge: base.textTheme.labelLarge?.copyWith(color: p.ink),
        );

    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: p.paper,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
