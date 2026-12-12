import 'package:flutter/material.dart';

import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const ZujiApp());
}

class ZujiApp extends StatelessWidget {
  const ZujiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '足迹 · 云游集章册',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const HomeShell(),
    );
  }
}
