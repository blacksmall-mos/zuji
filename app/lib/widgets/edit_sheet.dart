import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import '../utils/image_store.dart';
import 'glass.dart';

/// 长按印章 / 明信片 → 改文字、换媒体、整条删。
class EditSheet {
  /// 编辑一枚印章（改城市 / 备注 / 这一趟，可整条删）。
  static Future<void> showStamp(
    BuildContext context,
    AppState state,
    Stamp stamp,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StampEditor(state: state, stamp: stamp),
    );
  }

  /// 编辑一张明信片（改标题 / 备注 / 这一趟 + 换媒体，可整条删）。
  static Future<void> showMemory(
    BuildContext context,
    AppState state,
    Memory memory,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MemoryEditor(state: state, memory: memory),
    );
  }
}

InputDecoration _dec(String label) {
  return InputDecoration(
    labelText: label,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );
}

Future<bool?> _confirm(BuildContext context, String title, String message) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('删除'),
        ),
      ],
    ),
  );
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({
    required this.title,
    required this.child,
    required this.footer,
  });

  final String title;
  final Widget child;
  final Widget footer;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: p.paper2,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            child,
            const SizedBox(height: 20),
            footer,
          ],
        ),
      ),
    );
  }
}

class _StampEditor extends StatefulWidget {
  const _StampEditor({required this.state, required this.stamp});

  final AppState state;
  final Stamp stamp;

  @override
  State<_StampEditor> createState() => _StampEditorState();
}

class _StampEditorState extends State<_StampEditor> {
  late final _city = TextEditingController(text: widget.stamp.city);
  late final _note = TextEditingController(text: widget.stamp.note);
  late final _trip = TextEditingController(text: widget.stamp.trip);
  late DateTime _date = _stampDate(widget.stamp);

  static DateTime _stampDate(Stamp stamp) {
    final raw = DateTime(stamp.year, stamp.month, stamp.day);
    final today = DateTime.now();
    final last = DateTime(today.year, today.month, today.day);
    if (raw.isAfter(last)) return last;
    return raw;
  }

  @override
  void dispose() {
    _city.dispose();
    _note.dispose();
    _trip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return _SheetFrame(
      title: '编辑印章',
      child: Column(
        children: [
          TextField(controller: _city, decoration: _dec('城市')),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _pickDate,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                alignment: Alignment.centerLeft,
              ),
              child: Text(
                '盖章日期  ${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(controller: _note, maxLines: 2, decoration: _dec('备注')),
          const SizedBox(height: 12),
          TextField(controller: _trip, decoration: _dec('这一趟')),
        ],
      ),
      footer: Row(
        children: [
          OutlinedButton(
            onPressed: _delete,
            style: OutlinedButton.styleFrom(foregroundColor: p.stampRed),
            child: const Text('删除'),
          ),
          const Spacer(),
          FilledButton(onPressed: _save, child: const Text('保存')),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final last = DateTime(today.year, today.month, today.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1990),
      lastDate: last,
      helpText: '盖章日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null) return;
    setState(() => _date = picked);
  }

  Future<void> _save() async {
    final city = _city.text.trim();
    if (city.isEmpty) return;
    await widget.state.updateStamp(Stamp(
      id: widget.stamp.id,
      updatedAtMs: widget.stamp.updatedAtMs,
      city: city,
      year: _date.year,
      month: _date.month,
      day: _date.day,
      mark: widget.stamp.mark,
      rot: widget.stamp.rot,
      note: _note.text.trim(),
      lat: widget.stamp.lat,
      lng: widget.stamp.lng,
      trip: _trip.text.trim(),
      checkinId: widget.stamp.checkinId,
      customMarkPath: widget.stamp.customMarkPath,
    ));
    if (!mounted) return;
    Navigator.of(context).pop();
    showAppToast(context, '已更新「$city」');
  }

  Future<void> _delete() async {
    final ok = await _confirm(
      context,
      '删除印章',
      '删除「${widget.stamp.city}」？同一次打卡的明信片会一起删掉。',
    );
    if (ok != true || !mounted) return;
    await widget.state.deleteStamp(widget.stamp.id);
    if (!mounted) return;
    Navigator.of(context).pop();
    showAppToast(context, '已删除「${widget.stamp.city}」');
  }
}

class _MemoryEditor extends StatefulWidget {
  const _MemoryEditor({required this.state, required this.memory});

  final AppState state;
  final Memory memory;

  @override
  State<_MemoryEditor> createState() => _MemoryEditorState();
}

class _MemoryEditorState extends State<_MemoryEditor> {
  late final _title = TextEditingController(text: widget.memory.title);
  late final _note = TextEditingController(text: widget.memory.note);
  late final _trip = TextEditingController(text: widget.memory.trip);
  late final List<MediaItem> _media = List.of(widget.memory.media);

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _trip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return _SheetFrame(
      title: '编辑明信片',
      child: Column(
        children: [
          TextField(controller: _title, decoration: _dec('标题')),
          const SizedBox(height: 12),
          TextField(controller: _note, maxLines: 2, decoration: _dec('备注')),
          const SizedBox(height: 12),
          TextField(controller: _trip, decoration: _dec('这一趟')),
          const SizedBox(height: 16),
          _mediaStrip(p),
        ],
      ),
      footer: Row(
        children: [
          OutlinedButton(
            onPressed: _delete,
            style: OutlinedButton.styleFrom(foregroundColor: p.stampRed),
            child: const Text('删除'),
          ),
          const Spacer(),
          FilledButton(onPressed: _save, child: const Text('保存')),
        ],
      ),
    );
  }

  Widget _mediaStrip(AppPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('媒体（${mediaCountLabel(_media)}）', style: TextStyle(color: p.ink2, fontSize: 13)),
        const SizedBox(height: 8),
        SizedBox(
          height: 72,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (var i = 0; i < _media.length; i++) _mediaThumb(p, i),
              _addChip(p, Icons.photo_library_outlined, '照片', _addImages),
              const SizedBox(width: 8),
              _addChip(p, Icons.videocam_outlined, '视频', _addVideo),
            ],
          ),
        ),
      ],
    );
  }

  Widget _mediaThumb(AppPalette p, int i) {
    final item = _media[i];
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 72,
              height: 72,
              child: item.isImage
                  ? Image.file(
                      File(item.path),
                      cacheWidth: 144,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: p.fill,
                        child: Icon(Icons.broken_image_outlined, color: p.ink3),
                      ),
                    )
                  : item.thumbPath != null
                      ? Image.file(
                          File(item.thumbPath!),
                          cacheWidth: 144,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => ColoredBox(
                            color: const Color(0xFF1A2430),
                            child: Icon(Icons.play_arrow, color: p.amber),
                          ),
                        )
                      : ColoredBox(
                          color: const Color(0xFF1A2430),
                          child: Icon(Icons.play_arrow, color: p.amber),
                        ),
            ),
          ),
          Positioned(
            top: 2,
            right: 2,
            child: GestureDetector(
              onTap: () => setState(() => _media.removeAt(i)),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .6),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _addChip(AppPalette p, IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: p.fill,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.hairline),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: p.ink2, size: 20),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: p.ink2, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Future<void> _addImages() async {
    final items = await pickAndStoreImages();
    if (items.isNotEmpty) setState(() => _media.addAll(items));
  }

  Future<void> _addVideo() async {
    final item = await pickAndStoreVideo(ImageSource.gallery);
    if (item != null) setState(() => _media.add(item));
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) return;
    await widget.state.updateMemory(Memory(
      id: widget.memory.id,
      updatedAtMs: widget.memory.updatedAtMs,
      title: title,
      tag: widget.memory.tag,
      meta: widget.memory.meta,
      note: _note.text.trim(),
      icon: widget.memory.icon,
      media: _media,
      trip: _trip.text.trim(),
      checkinId: widget.memory.checkinId,
    ));
    if (!mounted) return;
    Navigator.of(context).pop();
    showAppToast(context, '已更新「$title」');
  }

  Future<void> _delete() async {
    final ok = await _confirm(
      context,
      '删除明信片',
      '删除「${widget.memory.title}」？同一次打卡的印章会一起删掉。',
    );
    if (ok != true || !mounted) return;
    await widget.state.deleteMemory(widget.memory.id);
    if (!mounted) return;
    Navigator.of(context).pop();
    showAppToast(context, '已删除「${widget.memory.title}」');
  }
}
