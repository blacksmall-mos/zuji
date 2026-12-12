import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../state/app_state.dart';
import '../theme/colors.dart';
import '../theme/fonts.dart';
import '../widgets/glass.dart';
import 'stamp.dart';

const _exportChannel = MethodChannel('zuji/export');

/// 导出护照：把封面 + 统计 + 印章墙渲染成一张分享图，保存到相册。
class ExportSheet {
  static Future<void> show(BuildContext context, AppState state) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ExportSheet(state: state),
    );
  }
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.state});
  final AppState state;
  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final boundary = _boundaryKey.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final bytes = data!.buffer.asUint8List();
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}${Platform.pathSeparator}zuji_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes);
      final ok = await _exportChannel.invokeMethod<bool>(
        'saveImage',
        {'path': file.path},
      );
      if (!mounted) return;
      showAppToast(context, ok == true ? '已保存到相册「Pictures/足迹」' : '保存失败，请检查存储权限');
    } catch (_) {
      if (mounted) showAppToast(context, '导出失败');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = widget.state;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: p.paper2,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: p.ink.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text('导出护照', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                child: Center(
                  child: RepaintBoundary(
                    key: _boundaryKey,
                    child: _poster(p, s),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download),
                label: Text(_saving ? '正在保存…' : '保存到相册'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _poster(AppPalette p, AppState s) {
    final now = DateTime.now();
    final today =
        '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}';
    return Container(
      width: 320,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [s.coverColor.hi, s.coverColor.mid, s.coverColor.lo],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.goldText.withValues(alpha: .72), width: 1.2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('云游集章册', style: AppFonts.title(p.goldText, size: 24, spacing: 2)),
            const SizedBox(height: 2),
            Text(
              'YÚNYÓU · STAMP JOURNAL',
              style: TextStyle(
                color: p.goldText.withValues(alpha: .72),
                fontSize: 10,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              s.name,
              style: TextStyle(
                color: p.goldText,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (s.signature.isNotEmpty)
              Text(
                s.signature,
                style: TextStyle(color: p.goldText.withValues(alpha: .78), fontSize: 12),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                _stat(p, '已集', '${s.cityCount} 城'),
                _stat(p, '点亮', '${s.provinceCount} 省'),
                _stat(p, '徽章', '${s.badgeCount} 枚'),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final st in s.stamps) StampView(stamp: st, size: 64, color: p.goldText),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              '生成于 $today',
              style: TextStyle(color: p.goldText.withValues(alpha: .7), fontSize: 11),
            ),
            const SizedBox(height: 4),
            Text('足迹 · 云游集章册', style: AppFonts.title(p.goldText, size: 14, spacing: 1)),
          ],
        ),
      ),
    );
  }

  Widget _stat(AppPalette p, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: p.goldText,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: p.goldText.withValues(alpha: .7),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
