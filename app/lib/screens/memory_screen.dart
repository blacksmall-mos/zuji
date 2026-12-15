import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';

import '../data/seed.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import '../utils/image_store.dart';
import '../widgets/detail_sheet.dart';
import '../widgets/edit_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/glass.dart';
import '../widgets/photo_gallery.dart';
import '../widgets/postcard_art.dart';
import '../widgets/share_postcard.dart';
import '../widgets/trip_sheet.dart';

/// 回忆页：明信片墙。
class MemoryScreen extends StatefulWidget {
  const MemoryScreen({
    super.key,
    required this.state,
    this.pushed = false,
    this.onlyWithMedia = false,
  });

  final AppState state;

  /// 作为独立路由打开（显示返回键、隐藏底部占位）。
  final bool pushed;

  /// 只显示带照片/视频的明信片（「我的明信片」入口）。
  final bool onlyWithMedia;

  @override
  State<MemoryScreen> createState() => _MemoryScreenState();
}

class _MemoryScreenState extends State<MemoryScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  final Set<String> _openTrips = <String>{};

  AppState get state => widget.state;
  bool get pushed => widget.pushed;
  bool get onlyWithMedia => widget.onlyWithMedia;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Memory> _applyQuery(List<Memory> source) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return source;
    return source.where((m) {
      final hay =
          '${m.title} ${m.tag} ${m.meta} ${m.note} ${m.trip}'.toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final base = onlyWithMedia
        ? state.memories.where((m) => m.media.isNotEmpty).toList()
        : state.memories;
    final items = _applyQuery(base);
    final searching = _query.trim().isNotEmpty;
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (pushed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back),
                          tooltip: '返回',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                        ),
                      ),
                    ),
                  Text(
                    onlyWithMedia ? '我的明信片' : '回忆',
                    style: Theme.of(context).textTheme.displayLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    onlyWithMedia
                        ? '带照片与视频的明信片都收在这里。'
                        : '把每一段旅程，做成一张明信片。',
                    style: TextStyle(color: p.ink2),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: '搜索城市、标签、备注…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '清空搜索',
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        ),
                  isDense: true,
                  filled: true,
                  fillColor: p.paper2,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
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
                    borderSide: BorderSide(color: p.ink2),
                  ),
                ),
              ),
            ),
          ),
          if (!onlyWithMedia && state.onThisDay.isNotEmpty)
            SliverToBoxAdapter(child: _onThisDayCard(context, p)),
          if (items.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                kind: EmptyKind.postcard,
                title: searching ? '没有找到相关明信片' : '还没有明信片',
                body: searching
                    ? '换个关键词试试。'
                    : onlyWithMedia
                        ? '去打卡时给明信片加张照片，就会出现在这里。'
                        : '点下方加号盖一枚章，这段路程会留在这里。',
              ),
            )
          else
            ..._tripSlivers(context, p, items),
        ],
      ),
    );
  }

  void _openGallery(BuildContext context, Memory m, {int index = 0}) {
    PhotoGalleryPage.open(
      context,
      items: m.media,
      initialIndex: index,
      title: m.title,
    );
  }

  Widget _onThisDayCard(BuildContext context, AppPalette p) {
    final items = state.onThisDay;
    final now = DateTime.now();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.celebration, color: p.warm, size: 18),
                const SizedBox(width: 8),
                Text('那年今日', style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 10),
            for (final s in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '${now.year - s.year} 年前的今天，你在「${s.city}」盖下了一枚章',
                  style: TextStyle(color: p.ink2, fontSize: 13, height: 1.4),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _tripSlivers(
    BuildContext context,
    AppPalette p,
    List<Memory> items,
  ) {
    final order = <String>[];
    final map = <String, List<Memory>>{};
    for (final m in items) {
      final key = m.trip.trim().isEmpty ? _cityOf(m) : m.trip.trim();
      if (!map.containsKey(key)) {
        order.add(key);
        map[key] = [];
      }
      map[key]!.add(m);
    }
    final groups = [for (final k in order) MapEntry(k, map[k]!)];
    final forceOpen = _query.trim().isNotEmpty;
    return [
      if (!forceOpen)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(
              '轻点一趟旅程，翻开这段路。',
              style: TextStyle(color: p.ink3, fontSize: 12),
            ),
          ),
        ),
      for (final g in groups) ...[
        Builder(builder: (context) {
          final open = forceOpen || _openTrips.contains(g.key);
          return SliverToBoxAdapter(
            child: _tripHeader(
              context,
              p,
              g.key,
              g.value.length,
              expanded: open,
              onTap: () => setState(() {
                if (_openTrips.contains(g.key)) {
                  _openTrips.remove(g.key);
                } else {
                  _openTrips.add(g.key);
                }
              }),
            ),
          );
        }),
        if (forceOpen || _openTrips.contains(g.key))
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _threaded(
                    p,
                    first: i == 0,
                    last: i == g.value.length - 1,
                    child: _postcard(context, p, g.value[i]),
                  ),
                ),
                childCount: g.value.length,
              ),
            ),
          ),
      ],
      SliverToBoxAdapter(child: SizedBox(height: pushed ? 40 : 112)),
    ];
  }

  String _cityOf(Memory m) {
    final idx = m.title.indexOf(' · ');
    return idx >= 0 ? m.title.substring(0, idx) : m.title;
  }

  Widget _tripHeader(
    BuildContext context,
    AppPalette p,
    String trip,
    int count, {
    required bool expanded,
    required VoidCallback onTap,
  }
  ) {
    final info = state.tripInfo(trip);
    final spent = state.tripSpent(trip);
    final money = spent == spent.roundToDouble()
        ? spent.toStringAsFixed(0)
        : spent.toStringAsFixed(2);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 18,
                      decoration: BoxDecoration(
                        color: p.warm,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        trip,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('$count 张',
                        style: TextStyle(color: p.ink3, fontSize: 13)),
                    IconButton(
                      tooltip: '编辑这段旅程',
                      onPressed: () => TripSheet.show(
                        context,
                        state,
                        trip,
                        onSaved: () {
                          if (mounted) setState(() {});
                        },
                      ),
                      icon: Icon(Icons.edit_outlined, color: p.ink3, size: 18),
                      visualDensity: VisualDensity.compact,
                      constraints:
                          const BoxConstraints(minWidth: 36, minHeight: 36),
                    ),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: Icon(Icons.expand_more, color: p.ink3, size: 22),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 14, top: 2),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (info != null && info.hasDates)
                        Text(
                          info.rangeLabel,
                          style: TextStyle(color: p.ink2, fontSize: 12),
                        ),
                      if (spent > 0)
                        Text(
                          '票据合计 ¥$money',
                          style: TextStyle(
                            color: p.warm,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      if (info == null || info.isUnfinished)
                        Text(
                          '这一趟还没写完',
                          style: TextStyle(
                            color: p.warm,
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                    ],
                  ),
                ),
                if (info != null && info.note.trim().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 14, top: 4),
                    child: Text(
                      info.note.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: p.ink2, fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _threaded(
    AppPalette p, {
    required bool first,
    required bool last,
    required Widget child,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: CustomPaint(
              painter: _ThreadPainter(
                color: p.stampRed,
                knot: p.warm,
                first: first,
                last: last,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: child),
        ],
      ),
    );
  }

  Widget _postcard(BuildContext context, AppPalette p, Memory m) {
    final grad = Seed.memoryGradients[m.icon]!;
    final media = m.media;
    return GlassCard(
      padding: EdgeInsets.zero,
      onTap: () => DetailSheet.show(
        context,
        title: m.title,
        hero: _hero(p, m, grad),
        tag: m.tag,
        meta: m.meta,
        note: m.note,
        actionLabel: media.isEmpty
            ? null
            : '查看媒体（${mediaCountLabel(media)}）',
        onAction: media.isEmpty
            ? null
            : () {
                Navigator.of(context).pop();
                _openGallery(context, m);
              },
        secondaryLabel: '分享明信片',
        onSecondary: () {
          Navigator.of(context).pop();
          SharePostcardSheet.show(context, m);
        },
      ),
      onLongPress: () => EditSheet.showMemory(context, state, m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: media.isNotEmpty
                ? _cover(p, m, grad, 156)
                : PostcardArt(memory: m, colors: grad, height: 156),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.fill,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        m.tag,
                        style: TextStyle(
                          color: p.warm,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        m.meta,
                        style: TextStyle(
                          color: p.ink2,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(m.note, style: TextStyle(color: p.ink2)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hero(AppPalette p, Memory m, List<Color> grad) {
    final media = m.media;
    if (media.isEmpty) return PostcardArt(memory: m, colors: grad, height: 150);
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: _cover(p, m, grad, 150),
        ),
        if (media.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: media.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                return GestureDetector(
                  onTap: () => _openGallery(context, m, index: i),
                  child: Stack(
                    children: [
                      _thumb(p, media[i], 64),
                      Positioned(
                        left: 6,
                        bottom: 4,
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: .95),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            shadows: const [
                              Shadow(blurRadius: 4, color: Colors.black54),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _cover(AppPalette p, Memory m, List<Color> grad, double height) {
    MediaItem? firstImage;
    for (final item in m.media) {
      if (item.isImage) {
        firstImage = item;
        break;
      }
    }
    if (firstImage != null) {
      return _photoCollage(m, firstImage, height, p, grad);
    }
    if (m.media.isNotEmpty && m.media.first.isVideo) {
      final thumb = m.media.first.thumbPath;
      if (thumb != null) {
        return SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.file(
                File(thumb),
                cacheWidth: 900,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _videoFallback(p, m, height),
              ),
              Center(child: _playRing()),
            ],
          ),
        );
      }
      return _videoFallback(p, m, height);
    }
    return _gradientHero(p, m, grad, height);
  }

  Widget _photoCollage(
    Memory m,
    MediaItem cover,
    double height,
    AppPalette p,
    List<Color> grad,
  ) {
    final extras = m.media.where((e) => e.path != cover.path).take(2).toList();
    final more = m.media.length - 1 - extras.length;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.file(
            File(cover.path),
            cacheWidth: 900,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) =>
                PostcardArt(memory: m, colors: grad, height: height),
          ),
          if (extras.isNotEmpty)
            Positioned(
              right: 12,
              bottom: 12,
              child: SizedBox(
                width: extras.length == 1 ? 52 : 78,
                height: 58,
                child: Stack(
                  children: [
                    for (var i = 0; i < extras.length; i++)
                      Positioned(
                        right: i * 22.0,
                        bottom: i * 6.0,
                        child: Transform.rotate(
                          angle: (i == 0 ? -0.08 : 0.1),
                          child: _thumb(p, extras[i], 48),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (more > 0)
            Positioned(
              right: 12,
              top: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: .55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '+$more',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _playRing() {
    return ClipOval(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: .22),
            border: Border.all(color: Colors.white.withValues(alpha: .7)),
          ),
          child: const Icon(Icons.play_arrow, color: Colors.white, size: 28),
        ),
      ),
    );
  }

  Widget _videoFallback(AppPalette p, Memory m, double height) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF243244), Color(0xFF8A6232)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              left: 12,
              top: 12,
              child: Text(
                'FILM',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ),
            Center(child: _playRing()),
          ],
        ),
      ),
    );
  }

  Widget _thumb(AppPalette p, MediaItem item, double size) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: size,
        height: size,
        child: item.isImage
            ? Image.file(
                File(item.path),
                cacheWidth: (size * 2).round(),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => ColoredBox(
                  color: p.fill,
                  child: Icon(Icons.broken_image_outlined, color: p.ink3, size: 18),
                ),
              )
            : item.thumbPath != null
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.file(
                        File(item.thumbPath!),
                        cacheWidth: (size * 2).round(),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _videoThumbFallback(p, size),
                      ),
                      Center(
                        child: Icon(
                          Icons.play_arrow,
                          color: Colors.white,
                          size: size * 0.4,
                          shadows: const [
                            Shadow(blurRadius: 4, color: Colors.black54),
                          ],
                        ),
                      ),
                    ],
                  )
                : _videoThumbFallback(p, size),
      ),
    );
  }

  Widget _videoThumbFallback(AppPalette p, double size) {
    return ColoredBox(
      color: const Color(0xFF1A2430),
      child: Icon(Icons.play_arrow, color: p.amber, size: size * 0.4),
    );
  }

  Widget _gradientHero(AppPalette p, Memory m, List<Color> grad, double height) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: grad,
        ),
      ),
      child: Center(
        child: _memoryIcon(
          m.icon,
          AppPalette.light.ink.withValues(alpha: .45),
        ),
      ),
    );
  }

  Widget _memoryIcon(MemoryIcon icon, Color color) {
    final map = <MemoryIcon, IconData>{
      MemoryIcon.postcard: Icons.photo,
      MemoryIcon.mountain: Icons.terrain,
      MemoryIcon.sea: Icons.waves,
    };
    return Icon(map[icon], color: color, size: 40);
  }
}

/// 明信片左侧的装订线：上下相连，每张卡片一颗结。
class _ThreadPainter extends CustomPainter {
  const _ThreadPainter({
    required this.color,
    required this.knot,
    required this.first,
    required this.last,
  });

  final Color color;
  final Color knot;
  final bool first;
  final bool last;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final line = Paint()
      ..color = color.withValues(alpha: .45)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    final top = first ? 18.0 : 0.0;
    final bottom = last ? 22.0 : size.height;
    canvas.drawLine(Offset(x, top), Offset(x, bottom), line);
    canvas.drawCircle(Offset(x, 18), 4.2, Paint()..color = knot);
    canvas.drawCircle(
      Offset(x, 18),
      4.2,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _ThreadPainter old) =>
      old.first != first || old.last != last || old.color != color;
}
