import 'package:flutter/material.dart';

/// 标题用的开源书卷体：霞鹜文楷 Lite（SIL OFL）。
/// 正文仍用系统字体，避免整页都变成书法。
class AppFonts {
  const AppFonts._();

  static const display = 'LXGWWenKai';

  static TextStyle title(
    Color color, {
    double size = 32,
    double spacing = 2,
    double height = 1.2,
  }) {
    return TextStyle(
      fontFamily: display,
      color: color,
      fontSize: size,
      fontWeight: FontWeight.w400,
      letterSpacing: spacing,
      height: height,
    );
  }
}
