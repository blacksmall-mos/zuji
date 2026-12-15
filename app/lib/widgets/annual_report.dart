import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/seed.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import '../theme/fonts.dart';
import '../utils/share_export.dart';
import 'glass.dart';
import 'stamp.dart';

/// 年度足迹报告：把某一年的统计与印章排成一张可保存的分享图。
class AnnualReportSheet {
  static Future<void> show(BuildContext context, AppState state, int year) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AnnualReportSheet(state: state, year: year),
    );
  }
}

class _AnnualReportSheet extends StatefulWidget {
  const _AnnualReportSheet({required this.state, required this.year});

  final AppState state;
  final int year;

  @override
  State<_AnnualReportSheet> createState() => _AnnualReportSheetState();
}

class _AnnualReportSheetState extends State<_AnnualReportSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await saveBoundaryToGallery(_boundaryKey, prefix: 'report');
    if (!mounted) return;
    setState(() => _saving = false);
    showAppToast(
      context,
      ok ? '已保存到相册「Pictures/足迹」' : '保存失败，请检查存储权限',
    );
  }

  @override
  Widget build(BuildContext context) {
    final sheetPalette = AppPalette.of(context);
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: sheetPalette.paper2,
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
                  color: sheetPalette.ink.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '${widget.year} 年度足迹报告',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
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
                label: Text(_saving ? '生成中…' : '保存图片'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _poster() {
    final p = AppPalette.light;
    final all = widget.state.stamps.where((s) => s.year == widget.year).toList();
    final cities = all.map((s) => s.city).toSet();
    final provinces = all.map((s) => Seed.provinceFor(s.city)).toSet();
    final trips = all
        .map((s) => s.trip.trim().isEmpty ? s.city : s.trip.trim())
        .toSet();
    final streak = AppState.longestStreak(all);
    final qrText = limitQrText(
        '足迹·云游集章册 ${widget.year} 年度足迹报告：${cities.length} 城 / '
        '${provinces.length} 省 / ${all.length} 枚章 / 连续 $streak 天');
    return Container(
      width: 340,
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
      decoration: BoxDecoration(
        color: p.paper,
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('足迹', style: AppFonts.title(p.ink, size: 24, spacing: 2)),
              const Spacer(),
              Text(
                '云游集章册',
                style: TextStyle(color: p.ink2, fontSize: 12, letterSpacing: 2),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            '${widget.year}',
            style: TextStyle(
              color: p.amber,
              fontSize: 42,
              fontWeight: FontWeight.w700,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '年度足迹报告',
            style: AppFonts.title(p.ink, size: 22, spacing: 2),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _stat(p, '${cities.length}', '座城市'),
              _stat(p, '${provinces.length}', '个省份'),
              _stat(p, '${all.length}', '枚印章'),
              _stat(p, '$streak', '天连续打卡'),
            ],
          ),
          const SizedBox(height: 18),
          Container(height: 1, color: p.hairline),
          const SizedBox(height: 16),
          Text(
            trips.isEmpty ? '这一年还没有盖下印章。' : '走过：${trips.join(' · ')}',
            style: TextStyle(color: p.ink2, fontSize: 12, height: 1.5),
          ),
          if (all.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final s in all.take(12)) StampView(stamp: s, size: 59),
              ],
            ),
          ] else ...[
            const SizedBox(height: 24),
            Center(
              child: Text(
                '下一趟旅程，等你来盖章。',
                style: TextStyle(color: p.ink3, fontSize: 13),
              ),
            ),
            const SizedBox(height: 24),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '步履赴云川，帧里藏山河',
                      style: TextStyle(color: p.ink2, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '扫码阅读这一年的文字摘要',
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
    );
  }

  Widget _stat(AppPalette p, String value, String label) {
    return Container(
      width: 140,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.paper2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(
            value,
            style: TextStyle(
              color: p.ink,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: p.ink2, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
