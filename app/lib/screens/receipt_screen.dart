import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import '../utils/image_store.dart';
import '../widgets/empty_state.dart';
import '../widgets/glass.dart';

/// 票据与纪念：车票 / 门票 / 登机牌 / 酒店单据的拍照归档。
class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({super.key, required this.state});

  final AppState state;

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen> {
  ReceiptCategory? _filter;

  Future<void> _add() async {
    final r = await showModalBottomSheet<Receipt>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReceiptSheet(trips: widget.state.tripNames),
    );
    if (r == null) return;
    await widget.state.addReceipt(r);
    if (mounted) showAppToast(context, '已添加「${r.displayTitle}」');
  }

  Future<void> _edit(Receipt receipt) async {
    final r = await showModalBottomSheet<Receipt>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ReceiptSheet(
        receipt: receipt,
        trips: widget.state.tripNames,
      ),
    );
    if (r == null) return;
    await widget.state.updateReceipt(r);
    if (mounted) showAppToast(context, '已保存');
  }

  Future<void> _delete(Receipt receipt) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除票据'),
        content: Text('确定删除「${receipt.displayTitle}」吗？'),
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
    if (ok != true) return;
    await widget.state.deleteReceipt(receipt.id);
    if (mounted) showAppToast(context, '已删除');
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Scaffold(
      backgroundColor: p.paper,
      appBar: AppBar(
        title: const Text('票据与纪念'),
        backgroundColor: p.paper,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListenableBuilder(
        listenable: widget.state,
        builder: (context, _) {
          final all = widget.state.receipts;
          final list = _filter == null
              ? all
              : all.where((r) => r.category == _filter).toList();
          final totals = <String, double>{};
          for (final r in all) {
            if (r.amount == null) continue;
            final key = r.trip.trim().isEmpty ? '未归入旅程' : r.trip.trim();
            totals[key] = (totals[key] ?? 0) + r.amount!;
          }
          return Column(
            children: [
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  children: [
                    _filterChip('全部', null),
                    for (final c in ReceiptCategory.values)
                      _filterChip(c.label, c),
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? EmptyState(
                        kind: EmptyKind.postcard,
                        title: all.isEmpty ? '还没有票据' : '这个分类下还没有票据',
                        body: all.isEmpty
                            ? '点右下角「添加票据」，把车票、门票、登机牌拍下来收进护照。'
                            : '换个分类看看，或点右下角添加一张。',
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                        children: [
                          if (totals.isNotEmpty) _totalsCard(totals),
                          for (final r in list) ...[
                            _card(r),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('添加票据'),
      ),
    );
  }

  Widget _filterChip(String label, ReceiptCategory? value) {
    final p = AppPalette.of(context);
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
        showCheckmark: false,
        selectedColor: p.navy,
        labelStyle: TextStyle(
          color: selected ? p.paper : p.ink2,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        side: BorderSide(color: p.hairline),
        backgroundColor: p.paper2,
      ),
    );
  }

  Widget _totalsCard(Map<String, double> totals) {
    final p = AppPalette.of(context);
    String money(double v) =>
        v == v.roundToDouble() ? '¥${v.toStringAsFixed(0)}' : '¥${v.toStringAsFixed(2)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.summarize_outlined, color: p.warm, size: 18),
                const SizedBox(width: 8),
                Text('按趟合计', style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 6),
            for (final e in totals.entries)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        e.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.ink2, fontSize: 13),
                      ),
                    ),
                    Text(
                      money(e.value),
                      style: TextStyle(
                        color: p.warm,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _card(Receipt r) {
    final p = AppPalette.of(context);
    final hasImage = r.imagePath.isNotEmpty && File(r.imagePath).existsSync();
    return GlassCard(
      padding: EdgeInsets.zero,
      onTap: () => _edit(r),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasImage)
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
              child: Image.file(
                File(r.imagePath),
                height: 170,
                width: double.infinity,
                cacheWidth: 900,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: p.fill,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              r.category.label,
                              style: TextStyle(
                                color: p.warm,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (r.date.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Text(
                              r.date,
                              style: TextStyle(color: p.ink3, fontSize: 12),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        r.displayTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (r.trip.trim().isNotEmpty || r.amount != null) ...[
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 10,
                          runSpacing: 2,
                          children: [
                            if (r.trip.trim().isNotEmpty)
                              Text(
                                '这一趟 · ${r.trip.trim()}',
                                style: TextStyle(color: p.ink3, fontSize: 12),
                              ),
                            if (r.amount != null)
                              Text(
                                r.amountLabel,
                                style: TextStyle(
                                  color: p.warm,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ],
                      if (r.note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          r.note,
                          style: TextStyle(color: p.ink2, fontSize: 13),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  tooltip: '删除',
                  onPressed: () => _delete(r),
                  icon: Icon(Icons.delete_outline, color: p.ink3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptSheet extends StatefulWidget {
  const _ReceiptSheet({this.receipt, this.trips = const []});

  final Receipt? receipt;
  final List<String> trips;

  @override
  State<_ReceiptSheet> createState() => _ReceiptSheetState();
}

class _ReceiptSheetState extends State<_ReceiptSheet> {
  late final TextEditingController _title;
  late final TextEditingController _note;
  late final TextEditingController _amount;
  late ReceiptCategory _category;
  late String _date;
  late String _imagePath;
  late String _trip;
  bool _picking = false;

  @override
  void initState() {
    super.initState();
    final r = widget.receipt;
    _title = TextEditingController(text: r?.title ?? '');
    _note = TextEditingController(text: r?.note ?? '');
    final a = r?.amount;
    _amount = TextEditingController(
      text: a == null
          ? ''
          : (a == a.roundToDouble()
              ? a.toStringAsFixed(0)
              : a.toStringAsFixed(2)),
    );
    _category = r?.category ?? ReceiptCategory.ticket;
    _date = r?.date ?? _today();
    _imagePath = r?.imagePath ?? '';
    _trip = r?.trip ?? '';
  }

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _amount.dispose();
    super.dispose();
  }

  static String _today() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _pickImage() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (ctx) => SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('拍照'),
                onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('从相册选择'),
                onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
              ),
            ],
          ),
        ),
      );
      if (source == null) return;
      final path = await pickAndStoreImage(source);
      if (path != null && mounted) setState(() => _imagePath = path);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_date) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: '选择票据日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked == null) return;
    setState(() {
      _date =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    });
  }

  void _submit() {
    final title = _title.text.trim();
    final base = widget.receipt;
    final raw = _amount.text.trim().replaceAll(',', '.');
    final parsed = raw.isEmpty ? null : double.tryParse(raw);
    final amount = (parsed == null || parsed < 0) ? null : parsed;
    final receipt = Receipt(
      id: base?.id ?? '',
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      title: title,
      category: _category,
      date: _date,
      note: _note.text.trim(),
      imagePath: _imagePath,
      amount: amount,
      trip: _trip.trim(),
    );
    Navigator.of(context).pop(receipt);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final hasImage = _imagePath.isNotEmpty && File(_imagePath).existsSync();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: p.paper2,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.receipt == null ? '添加票据' : '编辑票据',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 150,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: p.paper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.hairline),
                  ),
                  child: _picking
                      ? const Center(child: CircularProgressIndicator())
                      : hasImage
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: Image.file(
                                File(_imagePath),
                                cacheWidth: 900,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_outlined,
                                    color: p.ink3, size: 30),
                                const SizedBox(height: 6),
                                Text(
                                  '拍照或选择票据照片',
                                  style:
                                      TextStyle(color: p.ink3, fontSize: 13),
                                ),
                              ],
                            ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: '标题（可选）',
                  hintText: '如「杭州 → 苏州 G7306」',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in ReceiptCategory.values)
                    ChoiceChip(
                      label: Text(c.label),
                      selected: _category == c,
                      onSelected: (_) => setState(() => _category = c),
                      showCheckmark: false,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.event_outlined, size: 16),
                      label: Text(_date.isEmpty ? '选择日期' : _date),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: '金额（可选）',
                  prefixText: '¥ ',
                  hintText: '如 128 或 35.5',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '归入这一趟（可选）',
                style: TextStyle(color: p.ink3, fontSize: 12),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('不归入'),
                    selected: _trip.trim().isEmpty,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _trip = ''),
                  ),
                  for (final t in {
                    ...widget.trips,
                    if (_trip.trim().isNotEmpty) _trip.trim(),
                  })
                    ChoiceChip(
                      label: Text(t),
                      selected: _trip.trim() == t,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _trip = t),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: '备注（可选）',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: const Text('保存'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
