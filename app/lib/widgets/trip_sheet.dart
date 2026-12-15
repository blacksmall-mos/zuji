import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import 'glass.dart';

/// 编辑一段旅程：出发日、返程日、一句话备注。
class TripSheet extends StatefulWidget {
  const TripSheet({
    super.key,
    required this.state,
    required this.tripName,
  });

  final AppState state;
  final String tripName;

  static Future<void> show(
    BuildContext context,
    AppState state,
    String tripName, {
    VoidCallback? onSaved,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TripSheet(
        state: state,
        tripName: tripName,
      ),
    );
    onSaved?.call();
  }

  @override
  State<TripSheet> createState() => _TripSheetState();
}

class _TripSheetState extends State<TripSheet> {
  late final TextEditingController _note;
  String _start = '';
  String _end = '';

  @override
  void initState() {
    super.initState();
    final info = widget.state.tripInfo(widget.tripName);
    _note = TextEditingController(text: info?.note ?? '');
    _start = info?.startDate ?? '';
    _end = info?.endDate ?? '';
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<String?> _pickDate(String current, String help) async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(current) ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: help,
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null) return null;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${picked.year}-${two(picked.month)}-${two(picked.day)}';
  }

  Future<void> _save() async {
    var start = _start;
    var end = _end;
    if (start.isNotEmpty && end.isNotEmpty && end.compareTo(start) < 0) {
      final swap = start;
      start = end;
      end = swap;
    }
    await widget.state.saveTripInfo(
      TripInfo(
        name: widget.tripName,
        startDate: start,
        endDate: end,
        note: _note.text.trim(),
      ),
    );
    if (!mounted) return;
    showAppToast(context, '已保存这段旅程');
    Navigator.of(context).pop();
  }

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
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.tripName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Text('这一趟的旅程信息',
                    style: TextStyle(color: p.ink3, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final v = await _pickDate(_start, '选择出发日期');
                      if (v != null && mounted) setState(() => _start = v);
                    },
                    icon: const Icon(Icons.flight_takeoff, size: 16),
                    label: Text(_start.isEmpty ? '出发日' : _start,
                        overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final v = await _pickDate(_end, '选择返程日期');
                      if (v != null && mounted) setState(() => _end = v);
                    },
                    icon: const Icon(Icons.flight_land, size: 16),
                    label: Text(_end.isEmpty ? '返程日' : _end,
                        overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
            if (_start.isNotEmpty || _end.isNotEmpty)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(() {
                    _start = '';
                    _end = '';
                  }),
                  child: const Text('清空日期'),
                ),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: '一句话备注',
                hintText: '这一趟还没写完，写一句它的故事吧…',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _save,
                child: const Text('保存旅程'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
