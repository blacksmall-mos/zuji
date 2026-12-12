import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../models/models.dart';
import '../theme/colors.dart';
import '../theme/fonts.dart';
import 'glass.dart';
import 'stamp.dart';

const _exportChannel = MethodChannel('zuji/export');

/// 分享单枚印章：把一枚章渲染成一张分享图，保存到相册。
class ShareStampSheet {
  static Future<void> show(BuildContext context, Stamp stamp) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ShareStampSheet(stamp: stamp),
    );
  }
}

class _ShareStampSheet extends StatefulWidget {
  const _ShareStampSheet({required this.stamp});

  final Stamp stamp;

  @override
  State<_ShareStampSheet> createState() => _ShareStampSheetState();
}

class _ShareStampSheetState extends State<_ShareStampSheet> {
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
        '${dir.path}${Platform.pathSeparator}stamp_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes);
      final ok = await _exportChannel.invokeMethod<bool>(
        'saveImage',
        {'path': file.path},
      );
      if (!mounted) return;
      showAppToast(
        context,
        ok == true ? '已保存到相册「Pictures/足迹」' : '保存失败，请检查存储权限',
      );
    } catch (_) {
      if (mounted) showAppToast(context, '导出失败');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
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
            Text('分享这枚章', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 14),
            Flexible(
              child: SingleChildScrollView(
                child: Center(
                  child: RepaintBoundary(
                    key: _boundaryKey,
                    child: _poster(p),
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

  Widget _poster(AppPalette p) {
    final s = widget.stamp;
    final ym = '${s.year} · ${s.month.toString().padLeft(2, '0')}';
    return Container(
      width: 300,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('云游集章册', style: AppFonts.title(p.ink, size: 18, spacing: 2)),
          const SizedBox(height: 2),
          Text(
            'YÚNYÓU · STAMP JOURNAL',
            style: TextStyle(color: p.ink3, fontSize: 9, letterSpacing: 2),
          ),
          const SizedBox(height: 18),
          StampView(stamp: s, size: 200),
          const SizedBox(height: 16),
          Text(s.city, style: AppFonts.title(p.ink, size: 22, spacing: 1)),
          const SizedBox(height: 4),
          Text(ym, style: TextStyle(color: p.ink2, fontSize: 14)),
          if (s.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              s.note,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.ink2, fontSize: 13, height: 1.4),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            '步履赴云川，帧里藏山河',
            style: AppFonts.title(p.ink3, size: 12, spacing: 1),
          ),
        ],
      ),
    );
  }
}
