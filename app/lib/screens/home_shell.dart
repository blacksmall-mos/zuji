import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../widgets/brand_splash.dart';
import '../state/app_state.dart';
import '../widgets/badge_unlock.dart';
import '../sync/http_sync_backend.dart';
import '../sync/sync_models.dart';
import '../sync/sync_service.dart';
import '../utils/image_store.dart';
import '../theme/colors.dart';
import '../widgets/cover.dart';
import '../widgets/glass.dart';
import '../widgets/passport_sheet.dart';
import '../widgets/stamp_ceremony.dart';
import 'checkin_sheet.dart';
import 'memory_screen.dart';
import 'passport_screen.dart';
import 'profile_screen.dart';
import 'wishlist_screen.dart';

/// 主壳：底部玻璃导航 + 5 个 Tab（＋ 为打卡弹层）。
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final AppState _appState = AppState();
  int _index = 0;
  bool _ready = false;
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    _appState.restore().then((_) async {
      if (!mounted) return;
      setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  /// 触发一次云同步：按当前配置的服务器地址构建 HTTP 后端。
  Future<SyncReport> _sync() async {
    final url = _appState.serverUrl.trim();
    if (url.isEmpty) {
      throw Exception('未配置服务器地址');
    }
    final backend = HttpSyncBackend(baseUrl: url, token: _appState.serverToken);
    return SyncService(state: _appState, backend: backend).sync();
  }

  Future<void> _openCheckin({String? initialLocation}) async {
    final beforeBadges = _appState.unlockedBadges.map((b) => b.id).toSet();
    final loc = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          CheckinSheet(state: _appState, initialLocation: initialLocation),
    );
    if (loc != null && mounted) {
      final fresh = _appState.stamps.where((s) => s.city == loc);
      if (fresh.isNotEmpty) {
        final stamp = fresh.first;
        await StampCeremony.show(
          context,
          stamp,
          visit: AppState.visitOrdinal(_appState.stamps, stamp),
        );
      } else {
        showAppToast(context, '已盖下「$loc」印章');
      }
      if (mounted) {
        final freshBadges = _appState.unlockedBadges
            .where((b) => !beforeBadges.contains(b.id))
            .toList();
        if (freshBadges.isNotEmpty) {
          await BadgeUnlockOverlay.show(context, freshBadges);
        }
      }
    }
  }

  Future<void> _openCoverSheet() {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => ListenableBuilder(
        listenable: _appState,
        builder: (_, _) => CoverColorSheet(
          current: _appState.coverColor,
          hasImage: _appState.coverImagePath != null,
          emblemPath: _appState.coverEmblemPath,
          hasEmblem: _appState.coverEmblemPath != null,
          onSelected: _appState.setCoverColor,
          onPickImage: () async {
            final path = await pickAndStoreImage(ImageSource.gallery);
            if (path != null) await _appState.setCoverImage(path);
          },
          onResetImage: () => _appState.setCoverImage(null),
          onPickEmblem: () async {
            final path = await pickAndStoreImage(ImageSource.gallery);
            if (path != null) await _appState.setCoverEmblem(path);
          },
          onResetEmblem: () => _appState.setCoverEmblem(null),
        ),
      ),
    );
  }

  Future<void> _openPassport() async {
    final goCheckin = await PassportSheet.show(
      context,
      _appState,
      onEditCover: _openCoverSheet,
    );
    if (goCheckin == true && mounted) {
      _openCheckin();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready || !_splashDone) {
      return BrandSplash(
        onFinished: () {
          if (!mounted) return;
          setState(() => _splashDone = true);
        },
      );
    }
    return ListenableBuilder(
      listenable: _appState,
      builder: (context, _) => Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _index,
          children: [
            PassportScreen(
              state: _appState,
              coverImagePath: _appState.coverImagePath,
              onOpenPassport: _openPassport,
              onCheckin: (loc) => _openCheckin(initialLocation: loc),
            ),
            MemoryScreen(state: _appState),
            const SizedBox.shrink(), // 打卡走弹层
            WishlistScreen(
              state: _appState,
              onCheckin: (loc) => _openCheckin(initialLocation: loc),
            ),
            ProfileScreen(
              state: _appState,
              onOpenCover: _openCoverSheet,
              onSync: _sync,
            ),
          ],
        ),
        bottomNavigationBar: _GlassTabBar(
          index: _index,
          onSelect: (i) {
            if (i == 2) {
              _openCheckin();
            } else {
              setState(() => _index = i);
            }
          },
        ),
      ),
    );
  }
}

class _GlassTabBar extends StatelessWidget {
  const _GlassTabBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: p.paper2.withValues(alpha: .72),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.white.withValues(
                  alpha: Theme.of(context).brightness == Brightness.dark
                      ? .14
                      : .65,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: p.ink.withValues(alpha: .08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: SafeArea(
                top: false,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _tab(context, 0, Icons.book_outlined, Icons.book, '护照'),
                    _tab(
                      context,
                      1,
                      Icons.photo_library_outlined,
                      Icons.photo_library,
                      '回忆',
                    ),
                    _fab(context),
                    _tab(
                      context,
                      3,
                      Icons.explore_outlined,
                      Icons.explore,
                      '想去',
                    ),
                    _tab(context, 4, Icons.person_outline, Icons.person, '我的'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(
    BuildContext context,
    int i,
    IconData icon,
    IconData activeIcon,
    String label,
  ) {
    final p = AppPalette.of(context);
    final selected = index == i;
    final color = selected ? p.ink : p.ink3;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        onTap: () => onSelect(i),
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? activeIcon : icon, color: color, size: 24),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fab(BuildContext context) {
    final p = AppPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final bg = dark ? p.ink : p.navy;
    final fg = dark ? p.paper : Colors.white;
    return Semantics(
      button: true,
      label: '盖一枚新章',
      child: GestureDetector(
        onTap: () => onSelect(2),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bg,
            border: Border.all(color: Colors.white.withValues(alpha: .35)),
            boxShadow: [
              BoxShadow(
                color: bg.withValues(alpha: .35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(Icons.add, color: fg, size: 30),
        ),
      ),
    );
  }
}
