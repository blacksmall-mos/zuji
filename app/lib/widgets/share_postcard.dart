import 'dart:io';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/seed.dart';
import '../models/models.dart';
import '../theme/colors.dart';
import '../theme/fonts.dart';
import '../utils/share_export.dart';
import 'glass.dart';
import 'postcard_art.dart';

/// 分享一张明信片：把明信片渲染成分享图，附带可扫码的摘要二维码。
class SharePostcardSheet {
  static Future<void> show(BuildContext context, Memory memory) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SharePostcardSheet(memory: memory),
    );
  }
}

class _SharePostcardSheet extends StatefulWidget {
  const _SharePostcardSheet({required this.memory});

  final Memory memory;

  @override
  State<_SharePostcardSheet> createState() => _SharePostcardSheetState();
}

class _SharePostcardSheetState extends State<_SharePostcardSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await saveBoundaryToGallery(_boundaryKey, prefix: 'postcard');
    if (!mounted) return;
    setState(() => _saving = false);
    showAppToast(
      context,
      ok ? '已保存到相册「Pictures/足迹」' : '保存失败，请检查存储权限',
    );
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
            const SizedBox(height: 14),
            Text('分享明信片', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Center(
                  child: RepaintBoundary(
                    key: _boundaryKey,
                    child: _poster(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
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

  Widget _hero(AppPalette p, Memory m, List<Color> grad) {
    MediaItem? image;
    for (final item in m.media) {
      if (item.isImage && File(item.path).existsSync()) {
        image = item;
        break;
      }
    }
    if (image != null) {
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        child: Image.file(
          File(image.path),
          height: 170,
          width: double.infinity,
          cacheWidth: 1000,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) =>
              PostcardArt(memory: m, colors: grad, height: 170),
        ),
      );
    }
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: PostcardArt(memory: m, colors: grad, height: 170),
    );
  }

  Widget _poster() {
    final p = AppPalette.light;
    final m = widget.memory;
    final grad = Seed.memoryGradients[m.icon]!;
    final qrText = limitQrText(
        '足迹·云游集章册｜${m.title}｜${m.tag}｜${m.meta}'
        '${m.note.isEmpty ? '' : '｜${m.note}'}');
    return Container(
      width: 330,
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _hero(p, m, grad),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: p.fill,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    m.tag,
                    style: TextStyle(
                      color: p.warm,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  m.title,
                  style: AppFonts.title(p.ink, size: 22, spacing: 1),
                ),
                const SizedBox(height: 4),
                Text(m.meta, style: TextStyle(color: p.ink3, fontSize: 12)),
                if (m.note.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    m.note,
                    style: TextStyle(
                      color: p.ink2,
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Container(height: 1, color: p.hairline),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '步履赴云川，帧里藏山河',
                            style:
                                AppFonts.title(p.ink2, size: 12, spacing: 1),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '云游集章册 · 扫码阅读文字摘要',
                            style: TextStyle(color: p.ink3, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: p.hairline),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: QrImageView(
                        data: qrText,
                        version: QrVersions.auto,
                        size: 72,
                        backgroundColor: Colors.white,
                        errorStateBuilder: (context, err) => const Center(
                          child: Icon(Icons.qr_code_2, size: 32),
                        ),
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Colors.black87,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
