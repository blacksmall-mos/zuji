import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../data/seed.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import '../utils/image_store.dart';
import '../utils/location.dart';
import '../utils/tencent_geo.dart';
import '../widgets/draft_box.dart';
import '../widgets/glass.dart';
import '../widgets/stamp.dart';

/// 打卡底部弹层：地点 + 盖章样式 + 写体验 → 保存。
class CheckinSheet extends StatefulWidget {
  const CheckinSheet({
    super.key,
    required this.state,
    this.initialLocation,
  });

  final AppState state;

  /// 预填地点（如从心愿单「去打卡」带入）。
  final String? initialLocation;

  @override
  State<CheckinSheet> createState() => _CheckinSheetState();
}

class _CheckinSheetState extends State<CheckinSheet> {
  final _locController = TextEditingController();
  final _noteController = TextEditingController();
  final _tripController = TextEditingController();
  StampMark _mark = StampMark.mountain;
  final List<MediaItem> _media = [];
  double? _lat;
  double? _lng;
  bool _locating = false;
  bool _searching = false;
  bool _picking = false;
  bool _softWarned = false;
  bool _stamping = false;
  String? _editingDraftId;
  String? _customMarkPath;
  int? _customColor;

  static const _markIcons = <StampMark, IconData>{
    StampMark.mountain: Icons.terrain,
    StampMark.water: Icons.water,
    StampMark.city: Icons.location_city,
    StampMark.sea: Icons.waves,
    StampMark.temple: Icons.temple_buddhist,
    StampMark.food: Icons.restaurant,
    StampMark.snow: Icons.ac_unit,
    StampMark.town: Icons.cottage,
    StampMark.custom: Icons.auto_awesome,
  };
  static const _markLabels = <StampMark, String>{
    StampMark.mountain: '山峰',
    StampMark.water: '水波',
    StampMark.city: '城市',
    StampMark.sea: '海浪',
    StampMark.temple: '古塔',
    StampMark.food: '美食',
    StampMark.snow: '雪山',
    StampMark.town: '古镇',
    StampMark.custom: '自定义',
  };

  /// 可选印泥色（ARGB）。
  static const _inkColors = <int>[
    0xFF8E3428, // 朱砂红
    0xFF1E4D7B, // 靛青
    0xFF2A2824, // 松烟墨
    0xFF7A4E24, // 古铜
    0xFF3E5A47, // 墨绿
    0xFF2B4A66, // 藏蓝
    0xFF5A4030, // 深棕
    0xFF5A3E58, // 绛紫
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.initialLocation;
    if (initial != null && initial.trim().isNotEmpty) {
      _locController.text = initial.trim();
    }
    _locController.addListener(_onLoc);
  }

  void _onLoc() {
    if (mounted) setState(() {});
  }

  Future<void> _openDraftBox() async {
    final draft = await DraftBoxSheet.show(context, widget.state);
    if (!mounted || draft == null) return;
    setState(() {
      _editingDraftId = draft.id;
      _locController.text = draft.loc;
      _noteController.text = draft.note;
      _tripController.text = draft.trip;
      _mark = draft.mark;
      _lat = draft.lat;
      _lng = draft.lng;
      _customMarkPath = draft.customMarkPath;
      _customColor = draft.customColor;
      _media
        ..clear()
        ..addAll(draft.media);
    });
    showAppToast(context, '已载入草稿「${draft.loc.isEmpty ? '未命名' : draft.loc}」');
  }

  @override
  void dispose() {
    _locController.removeListener(_onLoc);
    _locController.dispose();
    _noteController.dispose();
    _tripController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    var loc = _locController.text.trim();
    if (loc.isEmpty) loc = '此刻';
    final note = _noteController.text.trim().isEmpty
        ? '到过这里，值得再来。'
        : _noteController.text.trim();
    setState(() => _stamping = true);
    await Future<void>.delayed(const Duration(milliseconds: 90));
    if (!mounted) return;
    setState(() => _stamping = false);
    await Future<void>.delayed(const Duration(milliseconds: 140));
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    widget.state.addCheckin(
      city: loc,
      mark: _mark,
      note: note,
      media: List<MediaItem>.from(_media),
      lat: _lat,
      lng: _lng,
      trip: _tripController.text,
      customMarkPath: _customMarkPath,
      customColor: _customColor,
    );
    if (_editingDraftId != null) {
      widget.state.deleteDraft(_editingDraftId!);
    }
    Navigator.pop(context, loc);
  }

  Future<void> _saveDraft() async {
    final isNew = _editingDraftId == null;
    final draft = CheckinDraft(
      id: _editingDraftId ?? '',
      loc: _locController.text.trim(),
      note: _noteController.text.trim(),
      mark: _mark,
      lat: _lat,
      lng: _lng,
      trip: _tripController.text.trim(),
      media: List<MediaItem>.from(_media),
      customMarkPath: _customMarkPath,
      customColor: _customColor,
    );
    if (draft.isEmpty) {
      showAppToast(context, '还没有内容可存');
      return;
    }
    final id = await widget.state.saveDraft(draft);
    if (!mounted) return;
    setState(() => _editingDraftId = id);
    showAppToast(context, isNew ? '已存进草稿箱' : '草稿已更新');
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: p.paper2,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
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
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text('打卡', style: Theme.of(context).textTheme.headlineMedium),
                    const Spacer(),
                    IconButton(
                      onPressed: _openDraftBox,
                      icon: const Icon(Icons.inbox_outlined),
                      tooltip: '草稿箱',
                      color: p.ink2,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('地点', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _locController,
                  decoration: _inputDecoration(p, '到过哪里？').copyWith(
                    suffixIcon: IconButton(
                      onPressed: _searching ? null : _search,
                      icon: _searching
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search, size: 20),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final q in Seed.quickLocations)
                      ActionChip(
                        label: Text(q),
                        onPressed: () => _locController.text = q,
                        backgroundColor: p.glassFill,
                        side: BorderSide(color: p.hairline),
                        labelStyle: TextStyle(color: p.ink),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_lat == null)
                  OutlinedButton.icon(
                    onPressed: _locating ? null : _locate,
                    icon: _locating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location, size: 18),
                    label: Text(_locating ? '定位中…' : '定位当前位置'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.ink,
                      side: BorderSide(color: p.hairline),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  )
                else
                  _locationBar(context),
                const SizedBox(height: 20),
                Text('盖章样式', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Center(child: _stampPreview()),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final m in StampMark.values) _markOption(context, m),
                  ],
                ),
                const SizedBox(height: 20),
                Text('章色', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '选一个印泥色；默认跟章形走。',
                  style: TextStyle(color: p.ink3, fontSize: 12),
                ),
                const SizedBox(height: 10),
                _inkColorRow(context, p),
                const SizedBox(height: 20),
                Text('写点体验', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _noteController,
                  maxLines: 3,
                  decoration: _inputDecoration(p, '这一程的风景与心情…'),
                ),
                const SizedBox(height: 20),
                Text('这一趟', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  '同一次出门的章会收在一起；留空则按城市归组。',
                  style: TextStyle(color: p.ink3, fontSize: 12),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _tripController,
                  decoration: _inputDecoration(p, '如「杭州三天」'),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text('照片与视频', style: Theme.of(context).textTheme.titleMedium),
                    const Spacer(),
                    Text(
                      _media.isEmpty
                          ? '无硬上限'
                          : '${mediaCountLabel(_media)} · ${formatBytes(mediaTotalBytes(_media))}',
                      style: TextStyle(color: p.ink2, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '超过约 $kSoftMediaCount 条或 ${formatBytes(kSoftTotalBytes)} 会提醒一次，仍可继续。',
                  style: TextStyle(color: p.ink3, fontSize: 12, height: 1.35),
                ),
                const SizedBox(height: 8),
                if (_media.isEmpty) _emptyPickRow(context) else _mediaGrid(context),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _saveDraft,
                        icon: const Icon(Icons.bookmark_outline, size: 18),
                        label: const Text('存草稿'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.ink,
                          side: BorderSide(color: p.hairline),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _stamping ? null : _save,
                        icon: const Icon(Icons.check),
                        label: const Text('盖下印章'),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final r = await locateCurrent();
    if (!mounted) return;
    if (r == null) {
      setState(() => _locating = false);
      showAppToast(context, '定位失败：请开启定位服务并授权');
      return;
    }
    // 逆地理编码：坐标 → 地名，自动填充地点框
    final name = await reverseGeocodeName(r.latitude, r.longitude);
    if (!mounted) return;
    setState(() {
      _locating = false;
      _lat = r.latitude;
      _lng = r.longitude;
      if (name != null && name.trim().isNotEmpty) {
        _locController.text = _fitCity(name);
      }
    });
    if (name == null || name.trim().isEmpty) {
      showAppToast(context, '地名自动填充失败：Key 每日配额可能已用尽');
    }
  }

  Widget _locationBar(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.fill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.my_location, color: p.amber, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '已定位：${_lat!.toStringAsFixed(4)}°, ${_lng!.toStringAsFixed(4)}°',
              style: TextStyle(color: p.ink, fontSize: 13),
            ),
          ),
          GestureDetector(
            onTap: () => setState(() {
              _lat = null;
              _lng = null;
            }),
            child: Icon(Icons.close, color: p.ink2, size: 18),
          ),
        ],
      ),
    );
  }

  String _fitCity(String s) => s.trim();

  Future<void> _search() async {
    final kw = _locController.text.trim();
    if (kw.isEmpty) {
      showAppToast(context, '先输入一个地点关键词');
      return;
    }
    setState(() => _searching = true);
    final results = await searchPlaces(kw, lat: _lat, lng: _lng);
    if (!mounted) return;
    setState(() => _searching = false);
    if (results.isEmpty) {
      showAppToast(context, '没找到相关地点');
      return;
    }
    _showResults(results);
  }

  void _showResults(List<GeoPlace> results) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) {
        final p = AppPalette.of(sheetCtx);
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Text(
                  '搜索结果',
                  style: Theme.of(sheetCtx).textTheme.titleMedium,
                ),
              ),
              for (final place in results)
                ListTile(
                  leading: Icon(Icons.place_outlined, color: p.amber),
                  title: Text(place.title),
                  subtitle: place.address.isEmpty ? null : Text(place.address),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    setState(() {
                      _locController.text = _fitCity(place.title);
                      _lat = place.lat;
                      _lng = place.lng;
                    });
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  Future<bool> _confirmSoftIfNeeded(List<MediaItem> incoming) async {
    if (_softWarned || incoming.isEmpty) return true;
    final msg = softLimitMessage(current: _media, incoming: incoming);
    if (msg == null) return true;
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final p = AppPalette.of(ctx);
        return AlertDialog(
          title: const Text('空间提醒'),
          content: Text(msg, style: TextStyle(color: p.ink2, height: 1.45)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('再看看'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('继续添加'),
            ),
          ],
        );
      },
    );
    if (go == true) _softWarned = true;
    return go == true;
  }

  Future<void> _appendMedia(List<MediaItem> incoming) async {
    if (incoming.isEmpty) return;
    final ok = await _confirmSoftIfNeeded(incoming);
    if (!ok || !mounted) return;
    setState(() {
      for (final item in incoming) {
        if (_media.any((e) => e.path == item.path)) continue;
        _media.add(item);
      }
    });
  }

  Future<void> _pickCameraPhoto() async {
    if (_picking) return;
    setState(() => _picking = true);
    final item = await pickAndStoreMedia(
      source: ImageSource.camera,
      kind: MediaKind.image,
    );
    if (!mounted) return;
    setState(() => _picking = false);
    if (item != null) await _appendMedia([item]);
  }

  Future<void> _pickAlbumPhotos() async {
    if (_picking) return;
    setState(() => _picking = true);
    final items = await pickAndStoreImages();
    if (!mounted) return;
    setState(() => _picking = false);
    await _appendMedia(items);
  }

  Future<void> _pickCameraVideo() async {
    if (_picking) return;
    setState(() => _picking = true);
    final item = await pickAndStoreVideo(ImageSource.camera);
    if (!mounted) return;
    setState(() => _picking = false);
    if (item != null) await _appendMedia([item]);
  }

  Future<void> _pickAlbumVideo() async {
    if (_picking) return;
    setState(() => _picking = true);
    final item = await pickAndStoreVideo(ImageSource.gallery);
    if (!mounted) return;
    setState(() => _picking = false);
    if (item != null) await _appendMedia([item]);
  }

  void _removeMedia(int index) {
    setState(() => _media.removeAt(index));
  }

  Widget _mediaButton(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback? onTap,
  ) {
    final p = AppPalette.of(context);
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        side: BorderSide(color: p.hairline),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget _emptyPickRow(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _mediaButton(
                context,
                Icons.camera_alt_outlined,
                '拍照',
                _picking ? null : _pickCameraPhoto,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _mediaButton(
                context,
                Icons.photo_library_outlined,
                '相册多选',
                _picking ? null : _pickAlbumPhotos,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _mediaButton(
                context,
                Icons.videocam_outlined,
                '拍视频',
                _picking ? null : _pickCameraVideo,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _mediaButton(
                context,
                Icons.video_library_outlined,
                '选视频',
                _picking ? null : _pickAlbumVideo,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _mediaGrid(BuildContext context) {
    final p = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _media.length + 1,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, i) {
            if (i == _media.length) return _addTile(context);
            return _thumbTile(context, i);
          },
        ),
        const SizedBox(height: 10),
        _emptyPickRow(context),
        if (_picking) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.amber,
                ),
              ),
              const SizedBox(width: 8),
              Text('正在加入媒体…', style: TextStyle(color: p.ink2, fontSize: 13)),
            ],
          ),
        ],
      ],
    );
  }

  Widget _addTile(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: p.glassFill,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: _picking ? null : _pickAlbumPhotos,
        borderRadius: BorderRadius.circular(14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.hairline),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add, color: p.amber, size: 28),
              const SizedBox(height: 4),
              Text('继续加', style: TextStyle(color: p.ink2, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumbTile(BuildContext context, int index) {
    final item = _media[index];
    final p = AppPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (item.isImage)
            Image.file(
              File(item.path),
              cacheWidth: 240,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => ColoredBox(
                color: Colors.black12,
                child: Icon(Icons.broken_image_outlined, color: p.ink3),
              ),
            )
          else
            ColoredBox(
              color: const Color(0xFF1A2430),
              child: Icon(Icons.play_circle_outline, color: p.goldText, size: 36),
            ),
          if (item.isVideo)
            Positioned(
              left: 6,
              top: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '视频',
                  style: TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            ),
          Positioned(
            top: 6,
            right: 6,
            child: GestureDetector(
              onTap: () => _removeMedia(index),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .55),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white, size: 14),
              ),
            ),
          ),
          Positioned(
            left: 6,
            bottom: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .45),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${index + 1}',
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(AppPalette p, String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: p.glassFill,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.hairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.hairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: p.amber, width: 1.5),
      ),
    );
  }

  Widget _stampPreview() {
    final now = DateTime.now();
    final city = _locController.text.trim().isEmpty ? '此刻' : _locController.text.trim();
    return AnimatedScale(
      scale: _stamping ? 0.84 : 1,
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      child: StampView(
        size: 112,
        stamp: Stamp(
          id: 'preview',
          updatedAtMs: 0,
          city: city,
          year: now.year,
          month: now.month,
          mark: _mark,
          rot: -6,
          customMarkPath: _customMarkPath,
          customColor: _customColor,
        ),
      ),
    );
  }

  Widget _markOption(BuildContext context, StampMark m) {
    final p = AppPalette.of(context);
    final selected = m == _mark;
    final color = selected ? p.amber : p.ink2;
    return GestureDetector(
      onTap: () =>
          m == StampMark.custom ? _pickCustomMark() : setState(() => _mark = m),
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? p.fill : p.glassFill,
              border: Border.all(
                color: selected ? p.amber : p.hairline,
                width: selected ? 2 : 1,
              ),
            ),
            child: m == StampMark.custom && _customMarkPath != null
                ? Image.file(
                    File(_customMarkPath!),
                    cacheWidth: 160,
                    fit: BoxFit.cover,
                  )
                : Icon(_markIcons[m]!, color: color, size: 26),
          ),
          const SizedBox(height: 6),
          Text(
            _markLabels[m]!,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _inkColorRow(BuildContext context, AppPalette p) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _inkSwatch(context, p, null, '默认'),
        for (final c in _inkColors) _inkSwatch(context, p, c, null),
      ],
    );
  }

  Widget _inkSwatch(BuildContext context, AppPalette p, int? color, String? label) {
    final selected = _customColor == color;
    return GestureDetector(
      onTap: () => setState(() => _customColor = color),
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color != null ? Color(color) : Colors.transparent,
              border: Border.all(
                color: selected ? p.amber : p.hairline,
                width: selected ? 3 : 1,
              ),
            ),
            child: color == null
                ? Center(
                    child: Icon(Icons.colorize, size: 16, color: p.ink2),
                  )
                : null,
          ),
          if (label != null) ...[
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 11, color: p.ink2)),
          ],
        ],
      ),
    );
  }

  Future<void> _pickCustomMark() async {
    final path = await pickAndStoreImage(ImageSource.gallery);
    if (!mounted || path == null) return;
    setState(() {
      _mark = StampMark.custom;
      _customMarkPath = path;
    });
  }
}
