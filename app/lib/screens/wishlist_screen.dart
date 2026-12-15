import 'dart:async';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import '../utils/tencent_geo.dart';
import '../widgets/detail_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/glass.dart';
import '../widgets/itinerary_sheet.dart';

/// 想去页：主题图鉴（可增删）+ 心愿单（可增删）。
class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key, required this.state, this.onCheckin});

  final AppState state;

  /// 从心愿单「去打卡」：把地点预填进打卡弹层。
  final void Function(String location)? onCheckin;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final collections = state.collections;
    final wishlist = state.wishlist;
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('想去', style: Theme.of(context).textTheme.displayLarge),
                  const SizedBox(height: 4),
                  Text('把想去的地方，列成一张清单。', style: TextStyle(color: p.ink2)),
                ],
              ),
            ),
          ),
          _sectionHeader(
            context,
            p,
            '主题图鉴',
            '清单',
            () => _addCollectionSheet(context),
          ),
          if (collections.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyState(
                kind: EmptyKind.wish,
                title: '还没有清单',
                body: '点右上角「添加清单」，把想去的地方收成一组。',
                compact: true,
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _themeCard(context, p, collections[i]),
                ),
                childCount: collections.length,
              ),
            ),
          ),
          _sectionHeader(
            context,
            p,
            '心愿单',
            '心愿',
            () => _addWishSheet(context),
          ),
          if (wishlist.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyState(
                kind: EmptyKind.wish,
                title: '还没有心愿',
                body: '点右上角「添加心愿」，记下一个想去的地方。',
                compact: true,
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _wishRow(context, p, wishlist[i]),
                ),
                childCount: wishlist.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context,
    AppPalette p,
    String title,
    String addLabel,
    VoidCallback onAdd,
  ) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: Text('添加$addLabel'),
              style: TextButton.styleFrom(
                foregroundColor: p.amber,
                minimumSize: const Size(48, 44),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _themeCard(BuildContext context, AppPalette p, ThemeCollection t) {
    return GlassCard(
      onTap: () => DetailSheet.show(
        context,
        title: t.title,
        tag: '主题图鉴',
        meta: t.desc,
        places: t.places,
        actionLabel: '收藏主题',
        onAction: () {
          Navigator.of(context).pop();
          showAppToast(context, '已收藏「${t.title}」');
        },
      ),
      onLongPress: () => _confirmDelete(
        context,
        '清单',
        t.title,
        () => state.deleteCollection(t.id),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  t.title,
                  style: Theme.of(context).textTheme.titleLarge,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.chevron_right, color: p.ink.withValues(alpha: .4)),
            ],
          ),
          const SizedBox(height: 6),
          Text(t.desc, style: TextStyle(color: p.ink2)),
          const SizedBox(height: 10),
          Text(
            '${t.places.length} 个目的地',
            style: TextStyle(
              color: p.amber,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _wishRow(BuildContext context, AppPalette p, WishItem w) {
    final visited = state.visitedCities.contains(_wishLocation(w));
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: () => DetailSheet.show(
        context,
        title: w.title,
        tag: visited ? '已去过' : w.tag,
        meta: w.desc,
        actionLabel: '规划行程',
        onAction: () {
          Navigator.of(context).pop();
          ItinerarySheet.show(context, state, w);
        },
      ),
      onLongPress: () => _confirmDelete(
        context,
        '心愿',
        w.title,
        () => state.deleteWishItem(w.id),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  w.title,
                  style: visited
                      ? TextStyle(
                          color: p.ink3,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          decoration: TextDecoration.lineThrough,
                        )
                      : Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  visited ? '已去过 · ${_wishLocation(w)}' : w.tag,
                  style: TextStyle(
                    color: visited ? p.amber : p.ink2,
                    fontSize: 12,
                    fontWeight: visited ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                if (w.hasPlan) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${w.planStart.isEmpty ? '未定出发' : w.planStart}'
                    '${w.planEnd.isEmpty ? '' : ' → ${w.planEnd}'}'
                    '${w.itinerary.isEmpty ? '' : ' · ${w.itinerary.length} 个事项'}',
                    style: TextStyle(color: p.ink3, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (visited)
            Icon(Icons.check_circle, color: p.amber)
          else
            FilledButton.icon(
              onPressed: () => onCheckin?.call(_wishLocation(w)),
              icon: const Icon(Icons.approval, size: 16),
              label: const Text('去打卡'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                visualDensity: VisualDensity.compact,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 取心愿单标题的城市部分（"苏州 · 拙政园" → "苏州"）作为预填地点，
  /// 与 Seed.provinceOf 对齐，保证「点亮 X 省」能正确统计。
  String _wishLocation(WishItem w) {
    final idx = w.title.indexOf(' · ');
    return idx >= 0 ? w.title.substring(0, idx) : w.title;
  }

  void _confirmDelete(
    BuildContext context,
    String kind,
    String name,
    Future<void> Function() doDelete,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('删除$kind'),
        content: Text('确定删除「$name」吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              doDelete();
              showAppToast(context, '已删除「$name」');
            },
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  Future<void> _addWishSheet(BuildContext context) async {
    final result = await _prompt(
      context,
      title: '添加心愿',
      fields: const [
        ('地点', '想去哪？如「成都 · 大熊猫基地」'),
        ('标签', '如「美食 · 自然」'),
        ('备注', '一句话说说为什么想去'),
      ],
    );
    if (result == null) return;
    final title = result[0].trim();
    if (title.isEmpty) return;
    await state.addWishItem(WishItem(
      title: title,
      tag: result[1].trim().isEmpty ? '想去的地方' : result[1].trim(),
      desc: result[2].trim(),
    ));
    if (context.mounted) showAppToast(context, '已添加「$title」');
  }

  Future<void> _addCollectionSheet(BuildContext context) async {
    final result = await showModalBottomSheet<(String, String, List<String>)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _CollectionSheet(),
    );
    if (result == null) return;
    final (title, desc, places) = result;
    if (title.trim().isEmpty) return;
    await state.addCollection(ThemeCollection(
      title: title.trim(),
      desc: desc.trim().isEmpty ? '自定义清单' : desc.trim(),
      places: places,
    ));
    if (context.mounted) showAppToast(context, '已添加「${title.trim()}」');
  }

  Future<List<String>?> _prompt(
    BuildContext context, {
    required String title,
    required List<(String, String)> fields,
  }) {
    return showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _PromptSheet(title: title, fields: fields),
    );
  }
}

/// 添加清单弹层：清单名 + 描述 + 目的地（可搜索下拉或手动输入）。
class _CollectionSheet extends StatefulWidget {
  const _CollectionSheet();

  @override
  State<_CollectionSheet> createState() => _CollectionSheetState();
}

class _CollectionSheetState extends State<_CollectionSheet> {
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _search = TextEditingController();
  final List<String> _places = [];
  List<GeoPlace> _results = const [];
  bool _searching = false;
  Timer? _debounce;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _search.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    final kw = q.trim();
    if (kw.isEmpty) {
      setState(() {
        _results = const [];
        _searching = false;
      });
      return;
    }
    setState(() {}); // 立即刷新 clear 按钮显隐
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      setState(() => _searching = true);
      try {
        final res = await searchPlaces(kw);
        if (mounted) {
          setState(() {
            _results = res;
            _searching = false;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _results = const [];
            _searching = false;
          });
        }
      }
    });
  }

  void _addPlace(String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    setState(() {
      if (!_places.contains(n)) _places.add(n);
      _search.clear();
      _results = const [];
      _searching = false;
    });
  }

  void _removePlace(String name) {
    setState(() => _places.remove(name));
  }

  InputDecoration _dec(String label, String hint) => InputDecoration(
        labelText: label,
        hintText: hint,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );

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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('添加清单', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              TextField(
                controller: _name,
                autofocus: true,
                decoration: _dec('清单名', '如「吃遍全国」'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _desc,
                decoration: _dec('一句话描述', '这条清单想收集什么'),
              ),
              const SizedBox(height: 16),
              Text('目的地', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              TextField(
                controller: _search,
                onChanged: _onSearch,
                onSubmitted: _addPlace,
                decoration: _dec('搜索或直接输入', '输入城市 / 景点名，点结果加入，回车直接添加')
                    .copyWith(
                  suffixIcon: _searching
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : (_search.text.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _search.clear();
                                setState(() => _results = const []);
                              },
                            )),
                ),
              ),
              if (_results.isNotEmpty) ...[
                const SizedBox(height: 4),
                Container(
                  decoration: BoxDecoration(
                    color: p.paper,
                    border: Border.all(color: p.hairline),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemCount: _results.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: p.hairline),
                    itemBuilder: (ctx, i) {
                      final r = _results[i];
                      return ListTile(
                        dense: true,
                        leading: Icon(Icons.place_outlined,
                            size: 18, color: p.amber),
                        title: Text(r.title,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: r.address.isEmpty
                            ? null
                            : Text(r.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    TextStyle(fontSize: 12, color: p.ink2)),
                        onTap: () => _addPlace(r.title),
                      );
                    },
                  ),
                ),
              ],
              if (_places.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final place in _places)
                      InputChip(
                        label: Text(place),
                        onDeleted: () => _removePlace(place),
                        deleteIconColor: p.ink2,
                        backgroundColor: p.paper,
                        side: BorderSide(color: p.hairline),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (_name.text.trim().isEmpty) {
                      showAppToast(context, '请先填写清单名');
                      return;
                    }
                    Navigator.of(context).pop((
                      _name.text,
                      _desc.text,
                      List<String>.from(_places),
                    ));
                  },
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

/// 通用输入弹层（多个文本框，返回各字段文本）。
class _PromptSheet extends StatefulWidget {
  const _PromptSheet({required this.title, required this.fields});

  final String title;
  final List<(String, String)> fields;

  @override
  State<_PromptSheet> createState() => _PromptSheetState();
}

class _PromptSheetState extends State<_PromptSheet> {
  late final List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = [for (final _ in widget.fields) TextEditingController()];
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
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
            Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            for (var i = 0; i < widget.fields.length; i++) ...[
              TextField(
                controller: _controllers[i],
                autofocus: i == 0,
                decoration: InputDecoration(
                  labelText: widget.fields[i].$1,
                  hintText: widget.fields[i].$2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              if (i < widget.fields.length - 1) const SizedBox(height: 12),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(
                  [for (final c in _controllers) c.text],
                ),
                child: const Text('保存'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
