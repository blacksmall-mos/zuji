import 'dart:math';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import '../theme/fonts.dart';
import 'detail_sheet.dart';
import 'paper_texture.dart';
import 'stamp.dart';
import 'trip_sheet.dart';

/// 路书：本月盖章月历、下一站，以及随机翻开的一页明信片。
class RoadbookSheet extends StatefulWidget {
  const RoadbookSheet({
    super.key,
    required this.state,
    this.onCheckin,
  });

  final AppState state;
  final void Function(String location)? onCheckin;

  static Future<void> show(
    BuildContext context,
    AppState state, {
    void Function(String location)? onCheckin,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RoadbookSheet(state: state, onCheckin: onCheckin),
    );
  }

  @override
  State<RoadbookSheet> createState() => _RoadbookSheetState();
}

class _RoadbookSheetState extends State<RoadbookSheet> {
  late DateTime _month;
  int? _day;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
    _day = now.day;
  }

  List<Stamp> _onDay(int day) {
    return widget.state.stamps
        .where(
          (s) => s.year == _month.year && s.month == _month.month && s.day == day,
        )
        .toList();
  }

  Set<int> get _markedDays => widget.state.stamps
      .where((s) => s.year == _month.year && s.month == _month.month)
      .map((s) => s.day)
      .toSet();

  void _shift(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _day = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final state = widget.state;
    final next = state.nextStop;
    final groups = state.tripGroups;
    final latestTrip = groups.isEmpty ? null : groups.first;
    final days = DateUtils.getDaysInMonth(_month.year, _month.month);
    final lead = DateTime(_month.year, _month.month, 1).weekday % 7;
    final marked = _markedDays;
    final selected = _day;
    final dayStamps = selected == null ? const <Stamp>[] : _onDay(selected);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      decoration: BoxDecoration(
        color: p.paper2,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: p.hairline,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('路书', style: AppFonts.title(p.ink, size: 28, spacing: 3)),
            const SizedBox(height: 4),
            Text(
              '这个月盖过章的日子，会在格子里留下一点朱砂。',
              style: TextStyle(color: p.ink2, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _monthButton(p, Icons.chevron_left, '上个月', () => _shift(-1)),
                Expanded(
                  child: Text(
                    '${_month.year}年${_month.month}月',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                _monthButton(p, Icons.chevron_right, '下个月', () => _shift(1)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final name in ['日', '一', '二', '三', '四', '五', '六'])
                  Expanded(
                    child: Center(
                      child: Text(
                        name,
                        style: TextStyle(color: p.ink3, fontSize: 12),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: lead + days,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: 44,
              ),
              itemBuilder: (context, index) {
                if (index < lead) return const SizedBox.shrink();
                final day = index - lead + 1;
                final has = marked.contains(day);
                final on = day == selected;
                return Semantics(
                  button: true,
                  label: has ? '$day日，有印章' : '$day日',
                  child: InkWell(
                    onTap: () => setState(() => _day = day),
                    customBorder: const CircleBorder(),
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: on ? p.ink : Colors.transparent,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$day',
                              style: TextStyle(
                                color: on ? p.paper2 : p.ink,
                                fontSize: 13,
                                fontWeight: has ? FontWeight.w700 : FontWeight.w400,
                                height: 1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: has
                                    ? (on ? p.warm : p.stampRed)
                                    : Colors.transparent,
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
            const SizedBox(height: 8),
            if (selected == null)
              Text('点一个日期，看那天盖下的章。', style: TextStyle(color: p.ink3, fontSize: 13))
            else if (dayStamps.isEmpty)
              Text(
                '${_month.month}月$selected日还没有印章。',
                style: TextStyle(color: p.ink3, fontSize: 13),
              )
            else
              for (final stamp in dayStamps)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  minVerticalPadding: 0,
                  minTileHeight: 48,
                  leading: StampView(stamp: stamp, size: 40),
                  title: Text(stamp.city),
                  subtitle: Text(
                    AppState.visitOrdinal(state.stamps, stamp) > 1
                        ? '第 ${AppState.visitOrdinal(state.stamps, stamp)} 次'
                        : stamp.note,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => DetailSheet.show(
                    context,
                    hero: Center(child: StampView(stamp: stamp, size: 120)),
                    title: stamp.city,
                    meta: '${stamp.year} · ${stamp.month.toString().padLeft(2, '0')}',
                    note: stamp.note,
                  ),
                ),
            if (latestTrip != null) ...[
              const SizedBox(height: 10),
              Divider(height: 1, color: p.hairline),
              const SizedBox(height: 12),
              _tripCard(
                context,
                p,
                latestTrip.key,
                state.tripInfo(latestTrip.key),
                latestTrip.value.length,
              ),
            ],
            if (next != null) ...[
              const SizedBox(height: 8),
              Divider(height: 1, color: p.hairline),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('下一站', style: TextStyle(color: p.ink3, fontSize: 12, letterSpacing: 2)),
                        const SizedBox(height: 2),
                        Text(
                          AppState.wishCity(next),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (next.planStart.isNotEmpty || next.planEnd.isNotEmpty)
                          Text(
                            next.planEnd.isEmpty
                                ? next.planStart
                                : next.planStart.isEmpty
                                    ? next.planEnd
                                    : '${next.planStart} → ${next.planEnd}',
                            style: TextStyle(color: p.ink2, fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: '去${AppState.wishCity(next)}盖章',
                    child: FilledButton(
                      onPressed: widget.onCheckin == null
                          ? null
                          : () {
                              final city = AppState.wishCity(next);
                              Navigator.of(context).pop();
                              widget.onCheckin!(city);
                            },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(44, 44),
                      ),
                      child: const Text('去盖章'),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: state.memories.isEmpty
                  ? null
                  : () => _PageDraw.show(context, state.memories),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                foregroundColor: p.ink,
                side: BorderSide(color: p.hairline),
              ),
              child: Text(state.memories.isEmpty ? '还没有可以翻开的明信片' : '翻开一页'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _monthButton(
    AppPalette p,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return Semantics(
      button: true,
      label: label,
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon, color: p.ink),
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      ),
    );
  }

  Widget _tripCard(
    BuildContext context,
    AppPalette p,
    String name,
    TripInfo? info,
    int memoryCount,
  ) {
    final state = widget.state;
    final spent = state.tripSpent(name);
    final money = spent == spent.roundToDouble()
        ? spent.toStringAsFixed(0)
        : spent.toStringAsFixed(2);
    final unfinished = info == null || info.isUnfinished;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        await TripSheet.show(
          context,
          state,
          name,
          onSaved: () {
            if (mounted) setState(() {});
          },
        );
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.paper,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.hairline),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 4,
              height: 40,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                color: p.warm,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '这一趟',
                    style: TextStyle(
                      color: p.ink3,
                      fontSize: 12,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    info?.note.trim().isNotEmpty == true
                        ? info!.note.trim()
                        : '这一趟还没写完',
                    style: TextStyle(
                      color: unfinished ? p.warm : p.ink2,
                      fontSize: 13,
                      fontStyle: unfinished ? FontStyle.italic : null,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 10,
                    runSpacing: 2,
                    children: [
                      if (info != null && info.hasDates)
                        Text(
                          info.rangeLabel,
                          style: TextStyle(color: p.ink3, fontSize: 12),
                        ),
                      Text(
                        '$memoryCount 张明信片',
                        style: TextStyle(color: p.ink3, fontSize: 12),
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
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.edit_outlined, color: p.ink3, size: 18),
          ],
        ),
      ),
    );
  }
}

class _PageDraw extends StatefulWidget {
  const _PageDraw({required this.memories});

  final List<Memory> memories;

  static Future<void> show(BuildContext context, List<Memory> memories) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '合上这一页',
      barrierColor: Colors.black.withValues(alpha: .46),
      pageBuilder: (context, _, _) => _PageDraw(memories: memories),
    );
  }

  @override
  State<_PageDraw> createState() => _PageDrawState();
}

class _PageDrawState extends State<_PageDraw> {
  final Random _rng = Random();
  late int _index = _rng.nextInt(widget.memories.length);

  void _another() {
    if (widget.memories.length < 2) return;
    setState(() {
      var next = _rng.nextInt(widget.memories.length - 1);
      if (next >= _index) next += 1;
      _index = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final memory = widget.memories[_index];
    return Material(
      type: MaterialType.transparency,
      child: GestureDetector(
        onTap: () => Navigator.of(context).maybePop(),
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: GestureDetector(
            onTap: () {},
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: Container(
                key: ValueKey(memory.id),
                width: 300,
                margin: const EdgeInsets.symmetric(horizontal: 28),
                decoration: BoxDecoration(
                  color: p.paper2,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .28),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    const Positioned.fill(child: PaperTexture(seed: 9)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '翻开的一页',
                            style: TextStyle(
                              color: p.ink3,
                              fontSize: 12,
                              letterSpacing: 3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            memory.title,
                            style: AppFonts.title(p.ink, size: 26, spacing: 1),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            memory.meta,
                            style: TextStyle(color: p.ink2, fontSize: 13),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            memory.note.isEmpty ? '这一页还没写下备注。' : memory.note,
                            style: TextStyle(
                              color: p.ink,
                              fontSize: 15,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: widget.memories.length < 2
                                  ? () => Navigator.of(context).maybePop()
                                  : _another,
                              style: TextButton.styleFrom(
                                foregroundColor: p.ink,
                                minimumSize: const Size(44, 44),
                              ),
                              child: Text(
                                widget.memories.length < 2 ? '合上' : '再翻一页',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
