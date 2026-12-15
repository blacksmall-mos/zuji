import 'package:flutter/material.dart';

import '../data/seed.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';
import '../theme/fonts.dart';
import '../widgets/cover.dart';
import '../widgets/footprint_map.dart';
import '../widgets/detail_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/stamp.dart';
import '../widgets/stamp_album.dart';
import '../widgets/annual_sheet.dart';
import '../widgets/edit_sheet.dart';
import '../widgets/share_stamp.dart';

/// 护照页：品牌标题 + 封面（点开内页）+ 集章进度 + 印章墙。
class PassportScreen extends StatelessWidget {
  const PassportScreen({
    super.key,
    required this.state,
    required this.onOpenPassport,
    this.onChangeCover,
    this.coverImagePath,
  });

  final AppState state;
  final VoidCallback onOpenPassport;
  final VoidCallback? onChangeCover;
  final String? coverImagePath;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _header(context, p)),
          SliverToBoxAdapter(child: _kicker(p, '封面')),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: CoverWidget(
                color: state.coverColor,
                goldText: p.goldText,
                cityCount: state.cityCount,
                provinceCount: state.provinceCount,
                badgeCount: state.badgeCount,
                coverImagePath: coverImagePath,
                onTap: onOpenPassport,
              ),
            ),
          ),
          SliverToBoxAdapter(child: _kicker(p, '进度')),
          SliverToBoxAdapter(child: _progressCard(context, p)),
          SliverToBoxAdapter(child: _kicker(p, '印章')),
          SliverToBoxAdapter(
            child: StampAlbum(
              stamps: state.stamps,
              coastalLeft: state.coastalLeft,
              coastalUnlocked: state.coastal,
              onStamp: (stamp) => _openStamp(context, stamp),
              onCoastal: () => _openCoastal(context),
              onLongPress: (stamp) => EditSheet.showStamp(context, state, stamp),
            ),
          ),
          SliverToBoxAdapter(child: _kicker(p, '回顾')),
          SliverToBoxAdapter(child: _moreCard(context, p)),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, AppPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '足迹',
                      style: AppFonts.title(p.ink, size: 36, spacing: 4),
                    ),
                  ),
                ),
              ),
              Semantics(
                button: true,
                label: '更换封面',
                child: TextButton(
                  onPressed: onChangeCover,
                  style: TextButton.styleFrom(
                    foregroundColor: p.ink,
                    minimumSize: const Size(44, 44),
                  ),
                  child: const Text('换封面'),
                ),
              ),
            ],
          ),
          Text(
            '步履赴云川，帧里藏山河',
            style: AppFonts.title(p.ink2, size: 15, spacing: 1.5, height: 1.3),
          ),
        ],
      ),
    );
  }

  Widget _kicker(AppPalette p, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
      child: Text(
        text,
        style: TextStyle(
          color: p.ink2,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 2,
        ),
      ),
    );
  }

  Widget _progressCard(BuildContext context, AppPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('集章进度', style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                Text(
                  '${state.cityCount} / ${Seed.goalCities} 城',
                  style: TextStyle(color: p.ink2, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: state.progress,
                minHeight: 8,
                backgroundColor: p.fill,
                valueColor: AlwaysStoppedAnimation<Color>(p.warm),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              state.coastalHint,
              style: TextStyle(color: p.ink2, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final name in state.provinces)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: p.fill,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      name,
                      style: TextStyle(
                        color: p.warm,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _moreCard(BuildContext context, AppPalette p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
      child: GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          children: [
            _entry(
              context,
              p,
              icon: Icons.map_outlined,
              label: '足迹地图',
              trailing: '${state.provinceCount} 省',
              onTap: () => FootprintMapSheet.show(context, state),
            ),
            Divider(height: 1, color: p.hairline),
            _entry(
              context,
              p,
              icon: Icons.auto_stories_outlined,
              label: '年度集章回顾',
              trailing: '${state.stamps.length} 枚',
              onTap: () => AnnualSheet.show(context, state),
            ),
          ],
        ),
      ),
    );
  }

  void _openStamp(BuildContext context, Stamp stamp) {
    final ym = '${stamp.year} · ${stamp.month.toString().padLeft(2, '0')}';
    DetailSheet.show(
      context,
      hero: Center(child: StampView(stamp: stamp, size: 132)),
      title: stamp.city,
      meta: ym,
      note: stamp.note,
      actionLabel: '分享这枚章',
      onAction: () {
        Navigator.of(context).pop();
        ShareStampSheet.show(context, stamp);
      },
    );
  }

  void _openCoastal(BuildContext context) {
    DetailSheet.show(
      context,
      title: Seed.coastalTitle,
      note: state.coastal
          ? '九座城都盖进护照的那一天，这枚徽章被点亮了。'
          : '集齐 ${Seed.coastalAt} 座城后点亮。现在 '
              '${state.cityCount} / ${Seed.coastalAt}，还差 ${state.coastalLeft} 城。',
    );
  }

  Widget _entry(
    BuildContext context,
    AppPalette p, {
    required IconData icon,
    required String label,
    required String trailing,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: '$label，$trailing',
      child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: p.amber),
            const SizedBox(width: 10),
            Text(label, style: Theme.of(context).textTheme.titleMedium),
            const Spacer(),
            Text(trailing, style: TextStyle(color: p.ink2, fontSize: 13)),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: p.ink.withValues(alpha: .4)),
          ],
        ),
        ),
      ),
      ),
    );
  }
}
