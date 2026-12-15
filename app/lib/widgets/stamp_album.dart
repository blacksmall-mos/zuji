import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme/colors.dart';
import 'empty_state.dart';
import 'paper_texture.dart';
import 'stamp.dart';

/// 护照内页：印章分页装订（每页 9 枚），左右滑动翻页带 3D 翻转。
class StampAlbum extends StatefulWidget {
  const StampAlbum({
    super.key,
    required this.stamps,
    required this.coastalLeft,
    required this.coastalUnlocked,
    required this.onStamp,
    required this.onCoastal,
    required this.onLongPress,
  });

  final List<Stamp> stamps;
  final int coastalLeft;
  final bool coastalUnlocked;
  final ValueChanged<Stamp> onStamp;
  final VoidCallback onCoastal;
  final ValueChanged<Stamp> onLongPress;

  @override
  State<StampAlbum> createState() => _StampAlbumState();
}

class _StampAlbumState extends State<StampAlbum> {
  static const _perPage = 9;
  late final PageController _controller;
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';
  int? _year;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  bool get _filtering => _query.trim().isNotEmpty || _year != null;

  List<Stamp> get _filteredStamps {
    final q = _query.trim().toLowerCase();
    return widget.stamps.where((s) {
      if (_year != null && s.year != _year) return false;
      if (q.isEmpty) return true;
      return s.city.toLowerCase().contains(q) ||
          s.note.toLowerCase().contains(q) ||
          s.mark.name.contains(q);
    }).toList();
  }

  void _applyFilter(VoidCallback change) {
    setState(change);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.hasClients) _controller.jumpToPage(0);
    });
  }

  /// 印章 + 沿海线徽章合成一个插槽列表，按 9 个一页切分。
  List<List<_Seal>> get _pages {
    final filtered = _filteredStamps;
    final seals = <_Seal>[
      for (final s in filtered) _Seal.stamp(s),
      if (!_filtering) const _Seal.coastal(),
    ];
    final pages = <List<_Seal>>[];
    for (var i = 0; i < seals.length; i += _perPage) {
      pages.add(seals.sublist(i, math.min(i + _perPage, seals.length)));
    }
    if (pages.isEmpty) pages.add(const []);
    return pages;
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final pages = _pages;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _filterBar(context, p),
          if (_filtering && _filteredStamps.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: EmptyState(
                kind: EmptyKind.stamp,
                title: '没有找到相关印章',
                body: '换个城市名 / 年份，或清空筛选试试。',
                compact: true,
              ),
            )
          else
            LayoutBuilder(
              builder: (context, c) {
                final cellW = (c.maxWidth - 40) / 3;
                final cellH = cellW / 0.68 + 32;
                final pageH = cellH * 3;
                return _book(context, p, pageH: pageH, pages: pages);
              },
            ),
        ],
      ),
    );
  }

  Widget _filterBar(BuildContext context, AppPalette p) {
    final years = widget.stamps.map((s) => s.year).toSet().toList()
      ..sort((a, b) => b.compareTo(a));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (v) => _applyFilter(() => _query = v),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: '搜索城市 / 备注…',
              prefixIcon: const Icon(Icons.search, size: 20),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: '清空搜索',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        _applyFilter(() => _query = '');
                      },
                    ),
              isDense: true,
              filled: true,
              fillColor: p.paper2,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
          if (years.length > 1) ...[
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _yearChip(p, null, '全部'),
                  for (final y in years) _yearChip(p, y, '$y'),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _yearChip(AppPalette p, int? value, String label) {
    final selected = _year == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: selected,
        label: '${value == null ? '全部年份' : '$value 年'}筛选',
        child: GestureDetector(
          onTap: () => _applyFilter(() => _year = value),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? p.ink : p.paper2,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: selected ? p.ink : p.hairline),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? p.paper2 : p.ink2,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _book(
    BuildContext context,
    AppPalette p, {
    required double pageH,
    required List<List<_Seal>> pages,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.paper2,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.hairline),
        boxShadow: [
          BoxShadow(
            color: p.ink.withValues(alpha: .06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            const Positioned.fill(child: PaperTexture(seed: 21)),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 22,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      p.ink.withValues(alpha: .08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 14,
              top: 18,
              bottom: 18,
              width: 8,
              child: CustomPaint(
                painter: _StitchPainter(p.stampRed),
                child: const SizedBox.expand(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 14, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.stamps.isEmpty
                              ? '这一页还空白'
                              : '左右滑动翻页 · 轻点印章看这段路程',
                          style: TextStyle(color: p.ink2, fontSize: 13),
                        ),
                      ),
                      Text(
                        _filtering
                            ? '${_filteredStamps.length} / ${widget.stamps.length} 枚'
                            : '${widget.stamps.length} 枚',
                        style: TextStyle(color: p.ink2, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: pageH,
                    child: widget.stamps.isEmpty
                        ? const EmptyState(
                            kind: EmptyKind.stamp,
                            title: '还没有印章',
                            body: '点下方加号，把第一座城盖在这一页上。',
                            compact: true,
                          )
                        : PageView.builder(
                            controller: _controller,
                            itemCount: pages.length,
                            itemBuilder: (context, i) => _Page3D(
                              page: i,
                              controller: _controller,
                              child: _page(context, p, pages[i]),
                            ),
                          ),
                  ),
                  const SizedBox(height: 6),
                  if (widget.stamps.isNotEmpty)
                    _footer(context, p, pages.length),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _page(BuildContext context, AppPalette p, List<_Seal> seals) {
    return Column(
      children: [
        for (var row = 0; row < 3; row++)
          Expanded(
            child: Row(
              children: [
                for (var col = 0; col < 3; col++)
                  Expanded(
                    child: row * 3 + col < seals.length
                        ? _slot(context, p, seals[row * 3 + col], row * 3 + col)
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _slot(BuildContext context, AppPalette p, _Seal seal, int index) {
    if (seal.coastal) {
      return _SealSlot(
        key: const ValueKey('coastal'),
        index: index,
        title: '沿海线',
        subtitle:
            widget.coastalUnlocked ? '已点亮' : '还差 ${widget.coastalLeft} 城',
        tilt: -1,
        onTap: widget.onCoastal,
        seal: (size) => CoastalStamp(
          left: widget.coastalLeft,
          locked: !widget.coastalUnlocked,
          size: size,
        ),
      );
    }
    final s = seal.stamp!;
    return _SealSlot(
      key: ValueKey(s.id),
      index: index,
      title: s.city,
      subtitle: '${s.year}.${s.month.toString().padLeft(2, '0')}',
      tilt: s.rot >= 0 ? 1 : -1,
      onTap: () => widget.onStamp(s),
      onLongPress: () => widget.onLongPress(s),
      seal: (size) => StampView(stamp: s, size: size),
    );
  }

  Widget _footer(BuildContext context, AppPalette p, int pageCount) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final cur = _controller.hasClients
            ? (_controller.page ?? 0).round().clamp(0, pageCount - 1)
            : 0;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < pageCount; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: i == cur ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == cur ? p.warm : p.ink.withValues(alpha: .18),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ],
            const SizedBox(width: 12),
            Text(
              '${cur + 1} / $pageCount',
              style: TextStyle(color: p.ink3, fontSize: 12),
            ),
          ],
        );
      },
    );
  }
}

/// 印章槽位或沿海线徽章槽位。
class _Seal {
  const _Seal.stamp(Stamp s)
      : stamp = s,
        coastal = false;
  const _Seal.coastal()
      : stamp = null,
        coastal = true;

  final Stamp? stamp;
  final bool coastal;
}

/// 翻页 3D 透视：页面绕中轴轻微旋转 + 淡出，模拟书本翻页。
class _Page3D extends StatelessWidget {
  const _Page3D({
    required this.page,
    required this.controller,
    required this.child,
  });

  final int page;
  final PageController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final pos = controller.hasClients ? (controller.page ?? 0.0) : 0.0;
        final offset = (pos - page).clamp(-1.0, 1.0);
        final t = Matrix4.identity()
          ..setEntry(3, 2, 0.0012)
          ..rotateY(offset * 0.6);
        return Transform(
          alignment: Alignment.center,
          transform: t,
          child: Opacity(
            opacity: (1 - offset.abs() * 0.6).clamp(0.4, 1.0),
            child: child,
          ),
        );
      },
    );
  }
}

class _SealSlot extends StatefulWidget {
  const _SealSlot({
    super.key,
    required this.index,
    required this.title,
    required this.subtitle,
    required this.tilt,
    required this.onTap,
    required this.seal,
    this.onLongPress,
  });

  final int index;
  final String title;
  final String subtitle;
  final double tilt;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget Function(double size) seal;

  @override
  State<_SealSlot> createState() => _SealSlotState();
}

class _SealSlotState extends State<_SealSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _land = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
  );
  Timer? _delay;
  bool _down = false;

  @override
  void initState() {
    super.initState();
    final wait = (widget.index * 70).clamp(0, 420);
    _delay = Timer(Duration(milliseconds: wait), () {
      if (mounted) _land.forward();
    });
  }

  @override
  void dispose() {
    _delay?.cancel();
    _land.dispose();
    super.dispose();
  }

  double _pop(double v) {
    if (v <= 0) return 1.22;
    if (v >= 1) return 1;
    final eased = Curves.easeOutCubic.transform(v);
    final bounce = math.sin(v * math.pi) * 0.06;
    return (1.22 - 0.22 * eased - bounce).clamp(0.92, 1.28);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      button: true,
      label: '${widget.title}，${widget.subtitle}',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) {
          setState(() => _down = false);
          widget.onTap();
        },
        onLongPress: widget.onLongPress,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _land,
          builder: (context, _) {
            final v = _land.value;
            final pop = _pop(v);
            final press = _down ? 0.92 : 1.0;
            return Opacity(
              opacity: v.clamp(0.0, 1.0),
              child: Transform.translate(
                offset: Offset(0, -14 * (1 - v)),
                child: Transform.rotate(
                  angle: widget.tilt * 0.12 * (1 - v),
                  child: Transform.scale(
                    scale: pop * press,
                    child: Column(
                      children: [
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, c) {
                              final size = math.min(c.maxWidth, c.maxHeight);
                              return Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (v < 0.98)
                                    Transform.scale(
                                      scale: 0.62 + 0.55 * v,
                                      child: Opacity(
                                        opacity: ((1 - v) * 0.7).clamp(0.0, 1.0),
                                        child: Container(
                                          width: size,
                                          height: size,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: p.stampRed,
                                              width: 1.6,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  Container(
                                    width: size * 0.92,
                                    height: size * 0.92,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: p.stampRed.withValues(alpha: .07),
                                    ),
                                  ),
                                  widget.seal(size),
                                ],
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          widget.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.ink3,
                            fontSize: 10,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StitchPainter extends CustomPainter {
  const _StitchPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: .55)
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    var y = 4.0;
    while (y < size.height - 2) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      y += 14;
    }
  }

  @override
  bool shouldRepaint(covariant _StitchPainter old) => old.color != color;
}
