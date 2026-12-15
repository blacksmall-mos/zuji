import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import 'glass.dart';

/// 心愿单的本地行程规划：起止日期 + 按天事项清单（纯本地保存）。
class ItinerarySheet {
  static Future<void> show(
    BuildContext context,
    AppState state,
    WishItem wish,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ItinerarySheet(state: state, wish: wish),
    );
  }
}

class _ItinerarySheet extends StatefulWidget {
  const _ItinerarySheet({required this.state, required this.wish});

  final AppState state;
  final WishItem wish;

  @override
  State<_ItinerarySheet> createState() => _ItinerarySheetState();
}

class _ItinerarySheetState extends State<_ItinerarySheet> {
  late WishItem _wish;

  @override
  void initState() {
    super.initState();
    _wish = widget.wish.normalized();
    if (!identical(_wish, widget.wish)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _save();
      });
    }
  }

  Future<void> _save() async {
    await widget.state.updateWishItem(_wish);
  }

  static String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate({required bool start}) async {
    final startDt = DateTime.tryParse(_wish.planStart);
    final endDt = DateTime.tryParse(_wish.planEnd);
    final first = start ? DateTime(2000) : (startDt ?? DateTime(2000));
    final last = start ? (endDt ?? DateTime(2100)) : DateTime(2100);
    var initial = DateTime.tryParse(start ? _wish.planStart : _wish.planEnd) ??
        DateTime.now();
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: start ? '选择出发日期' : '选择返程日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null) return;
    setState(() {
      _wish = start
          ? _wish.copyWith(planStart: _fmt(picked))
          : _wish.copyWith(planEnd: _fmt(picked));
    });
    await _save();
  }

  Future<void> _addItem() async {
    final added = await showDialog<ItineraryItem>(
      context: context,
      builder: (_) => _ItineraryItemDialog(initialDate: _wish.planStart),
    );
    if (added == null) return;
    setState(() {
      _wish = _wish.copyWith(
        itinerary: [..._wish.itinerary, added],
      );
    });
    await _save();
  }

  Future<void> _toggle(int index, bool? value) async {
    final list = [..._wish.itinerary];
    list[index] = list[index].copyWith(done: value ?? false);
    setState(() => _wish = _wish.copyWith(itinerary: list));
    await _save();
  }

  Future<void> _remove(int index) async {
    final list = [..._wish.itinerary]..removeAt(index);
    setState(() => _wish = _wish.copyWith(itinerary: list));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final items = [..._wish.itinerary];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: BoxDecoration(
          color: p.paper2,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
              Text('行程规划', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 2),
              Text(
                _wish.title,
                style: TextStyle(color: p.ink2, fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(start: true),
                      icon: const Icon(Icons.flight_takeoff, size: 16),
                      label: Text(
                        _wish.planStart.isEmpty ? '出发日期' : _wish.planStart,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(start: false),
                      icon: const Icon(Icons.flight_land, size: 16),
                      label: Text(
                        _wish.planEnd.isEmpty ? '返程日期' : _wish.planEnd,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: items.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 26),
                        child: Center(
                          child: Text(
                            '还没有行程事项，点下方添加这一天想做什么。',
                            style: TextStyle(color: p.ink3, fontSize: 13),
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          children: [
                            for (var i = 0; i < items.length; i++)
                              Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: p.paper,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: p.hairline),
                                ),
                                child: Row(
                                  children: [
                                    Checkbox(
                                      value: items[i].done,
                                      onChanged: (v) => _toggle(i, v),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            items[i].date.isEmpty
                                                ? '未定日期'
                                                : items[i].date,
                                            style: TextStyle(
                                              color: p.amber,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            items[i].title,
                                            style: TextStyle(
                                              color: items[i].done
                                                  ? p.ink3
                                                  : p.ink,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              decoration: items[i].done
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                          ),
                                          if (items[i].note.isNotEmpty)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                  top: 2),
                                              child: Text(
                                                items[i].note,
                                                style: TextStyle(
                                                  color: p.ink2,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: '删除',
                                      onPressed: () => _remove(i),
                                      icon: Icon(Icons.close,
                                          size: 18, color: p.ink3),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add),
                  label: const Text('添加行程事项'),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '行程信息仅保存在本机，不会上传到云端。',
                style: TextStyle(color: p.ink3, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ItineraryItemDialog extends StatefulWidget {
  const _ItineraryItemDialog({required this.initialDate});

  final String initialDate;

  @override
  State<_ItineraryItemDialog> createState() => _ItineraryItemDialogState();
}

class _ItineraryItemDialogState extends State<_ItineraryItemDialog> {
  late final TextEditingController _date;
  final _title = TextEditingController();
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _date = TextEditingController(
      text: widget.initialDate.isNotEmpty ? widget.initialDate : today,
    );
  }

  @override
  void dispose() {
    _date.dispose();
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('添加行程事项'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _date,
              decoration: const InputDecoration(
                labelText: '日期（YYYY-MM-DD）',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _title,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: '要做什么',
                hintText: '如「西湖骑行」',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _note,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: '备注（可选）',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        TextButton(
          onPressed: () {
            final title = _title.text.trim();
            if (title.isEmpty) {
              showAppToast(context, '请填写要做的事');
              return;
            }
            Navigator.of(context).pop(ItineraryItem(
              id: genSyncId(),
              date: _date.text.trim(),
              title: title,
              note: _note.text.trim(),
            ));
          },
          child: const Text('添加'),
        ),
      ],
    );
  }
}
