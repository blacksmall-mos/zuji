import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config/app_config.dart';
import '../state/app_state.dart';
import '../sync/sync_models.dart';
import '../theme/colors.dart';
import '../utils/backup_service.dart';
import '../utils/image_store.dart';
import '../widgets/badge_sheet.dart';
import '../widgets/glass.dart';
import '../widgets/export_passport.dart';
import 'memory_screen.dart';
import 'receipt_screen.dart';

/// 我的页：头像 / 昵称 / 个签（可编辑）+ 统计 + 设置。
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.state,
    required this.onOpenCover,
    required this.onSync,
  });

  final AppState state;
  final VoidCallback onOpenCover;

  /// 触发一次云同步。
  final Future<SyncReport> Function() onSync;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _syncing = false;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final s = widget.state;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
        children: [
          _header(context, p, s),
          const SizedBox(height: 24),
          _sectionTitle(context, '个性化'),
          const SizedBox(height: 8),
          _card(context, [
            _row(
              context,
              icon: Icons.palette_outlined,
              label: '护照封面与图标',
              trailing: Text(
                s.coverColor.name,
                style: TextStyle(color: p.ink2),
              ),
              onTap: widget.onOpenCover,
            ),
          ]),
          const SizedBox(height: 20),
          _sectionTitle(context, '我的收藏'),
          const SizedBox(height: 8),
          _card(context, [
            _row(
              context,
              icon: Icons.emoji_events_outlined,
              label: '成就徽章',
              trailing: Text(
                '${s.badgeCount} / ${s.badgeTotal}',
                style: TextStyle(color: p.ink2),
              ),
              onTap: () => BadgeSheet.show(context, s),
            ),
            _divider(p),
            _row(
              context,
              icon: Icons.photo_album_outlined,
              label: '我的明信片',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MemoryScreen(
                    state: widget.state,
                    pushed: true,
                    onlyWithMedia: true,
                  ),
                ),
              ),
            ),
            _divider(p),
            _row(
              context,
              icon: Icons.receipt_long_outlined,
              label: '票据与纪念',
              trailing: Text(
                '${s.receipts.length} 张',
                style: TextStyle(color: p.ink2),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ReceiptScreen(state: widget.state),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 20),
          if (kCloudSyncEnabled) ...[
            _sectionTitle(context, '云同步'),
            const SizedBox(height: 8),
            _card(context, [
              _syncRow(context),
              _divider(p),
              _serverUrlRow(context),
              _divider(p),
              _serverTokenRow(context),
            ]),
          ] else ...[
            _sectionTitle(context, '数据存储'),
            const SizedBox(height: 8),
            _card(context, [
              _row(
                context,
                icon: Icons.smartphone_outlined,
                label: '本地版 · 数据仅保存在本机',
                onTap: () =>
                    showAppToast(context, '当前为本地版，无需服务器；换机请用下方“整本备份”迁移'),
              ),
            ]),
          ],
          const SizedBox(height: 20),
          _sectionTitle(context, '整本备份'),
          const SizedBox(height: 8),
          _card(context, [
            _row(
              context,
              icon: Icons.upload_file_outlined,
              label: '导出备份（含照片视频）',
              onTap: () => _exportBackup(context),
            ),
            _divider(p),
            _row(
              context,
              icon: Icons.download_outlined,
              label: '从备份恢复',
              onTap: () => _importBackup(context),
            ),
          ]),
          const SizedBox(height: 20),
          _sectionTitle(context, '通用'),
          const SizedBox(height: 8),
          _card(context, [
            _row(
              context,
              icon: Icons.backup_outlined,
              label: '导出护照图片',
              onTap: () => ExportSheet.show(context, widget.state),
            ),
            _divider(p),
            _row(
              context,
              icon: Icons.info_outline,
              label: '关于足迹',
              onTap: () => showAppToast(context, '足迹 · 云游集章册 v1.0.0'),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, AppPalette p, AppState s) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () => _avatarSheet(context),
          child: Stack(
            children: [
              _avatar(context, s),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: p.amber,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.paper2, width: 2),
                  ),
                  child: Icon(Icons.photo_camera, size: 12, color: p.paper2),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: GestureDetector(
            onTap: () => _editProfileSheet(context),
            behavior: HitTestBehavior.opaque,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        s.name,
                        style: Theme.of(context).textTheme.headlineMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.edit_outlined, size: 16, color: p.ink3),
                  ],
                ),
                if (s.signature.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    s.signature,
                    style: TextStyle(color: p.ink2, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  '集章 ${s.stamps.length} · 明信片 ${s.memories.length} · 心愿 ${s.wishlist.length}',
                  style: TextStyle(color: p.ink2, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _avatar(BuildContext context, AppState s) {
    final p = AppPalette.of(context);
    final path = s.avatarPath;
    if (path != null && path.isNotEmpty) {
      return CircleAvatar(
        radius: 32,
        backgroundColor: p.fill,
        backgroundImage: ResizeImage(FileImage(File(path)), width: 192),
      );
    }
    return CircleAvatar(
      radius: 32,
      backgroundColor: p.fill,
      child: Text(
        '足',
        style: TextStyle(
          color: p.amber,
          fontSize: 26,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Future<void> _avatarSheet(BuildContext context) async {
    final p = AppPalette.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: p.paper2,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('从相册选择头像'),
                onTap: () => Navigator.of(ctx).pop('gallery'),
              ),
              if (widget.state.avatarPath != null)
                ListTile(
                  leading: const Icon(Icons.restart_alt),
                  title: const Text('恢复默认头像'),
                  onTap: () => Navigator.of(ctx).pop('reset'),
                ),
            ],
          ),
        ),
      ),
    );
    if (action == 'gallery') {
      final path = await pickAndStoreImage(ImageSource.gallery);
      if (path != null && context.mounted) {
        await widget.state.setAvatar(path);
        if (context.mounted) showAppToast(context, '头像已更新');
      }
    } else if (action == 'reset') {
      await widget.state.setAvatar(null);
      if (context.mounted) showAppToast(context, '已恢复默认头像');
    }
  }

  Future<void> _editProfileSheet(BuildContext context) async {
    final result = await showModalBottomSheet<List<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _EditProfileSheet(
        name: widget.state.name,
        signature: widget.state.signature,
      ),
    );
    if (result == null) return;
    final name = result[0].trim();
    if (name.isEmpty) {
      if (context.mounted) showAppToast(context, '昵称不能为空');
      return;
    }
    await widget.state.updateProfile(name: name, signature: result[1].trim());
    if (context.mounted) showAppToast(context, '资料已保存');
  }

  Widget _sectionTitle(BuildContext context, String t) {
    final p = AppPalette.of(context);
    return Text(
      t,
      style: TextStyle(
        color: p.ink2,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _card(BuildContext context, List<Widget> children) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(children: children),
    );
  }

  Widget _row(
    BuildContext context, {
    required IconData icon,
    required String label,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final p = AppPalette.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(icon, color: p.amber),
      title: Text(label),
      trailing:
          trailing ??
          Icon(Icons.chevron_right, color: p.ink.withValues(alpha: .4)),
      onTap: onTap,
    );
  }

  Future<void> _exportBackup(BuildContext context) async {
    final path = await BackupService(widget.state).exportBackup();
    if (!context.mounted) return;
    showAppToast(context, path == null ? '已取消导出' : '备份已导出');
  }

  Future<void> _importBackup(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('从备份恢复'),
        content: const Text('恢复会用备份内容覆盖当前数据，确定继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('继续'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final done = await BackupService(widget.state).importBackup();
    if (!context.mounted) return;
    showAppToast(context, done ? '恢复完成' : '恢复失败或已取消');
  }

  Widget _syncRow(BuildContext context) {
    final p = AppPalette.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(Icons.cloud_outlined, color: p.amber),
      title: const Text('立即同步'),
      subtitle: Text(
        _syncing ? '正在同步…' : _lastSyncText(widget.state.lastSyncAtMs),
        style: TextStyle(color: p.ink2, fontSize: 12),
      ),
      trailing: _syncing
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2, color: p.amber),
            )
          : Icon(Icons.sync, color: p.ink.withValues(alpha: .4)),
      onTap: _handleSync,
    );
  }

  Future<void> _handleSync() async {
    if (_syncing) return;
    if (widget.state.serverUrl.trim().isEmpty) {
      showAppToast(context, '请先在上方设置服务器地址');
      return;
    }
    setState(() => _syncing = true);
    try {
      final r = await widget.onSync();
      if (mounted) {
        showAppToast(
          context,
          r.hasChanges
              ? '同步完成：从云端拉回 ${r.pulledStamps} 枚印章 · ${r.pulledMemories} 张明信片'
                    '${r.pulledDeleted > 0 ? ' · 云端删除 ${r.pulledDeleted} 项' : ''}'
              : '已是最新 · 共 ${r.stampCount} 枚印章 / ${r.memoryCount} 张明信片',
        );
      }
    } catch (e) {
      if (mounted) {
        showAppToast(
          context,
          e.toString().contains('鉴权') ? '同步口令不正确，请检查后重试' : '同步失败，请稍后再试',
        );
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Widget _serverUrlRow(BuildContext context) {
    final p = AppPalette.of(context);
    final url = widget.state.serverUrl;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(Icons.dns_outlined, color: p.amber),
      title: const Text('服务器地址'),
      subtitle: Text(
        url.isEmpty ? '未配置，点击设置' : url,
        style: TextStyle(color: p.ink2, fontSize: 12),
      ),
      trailing: Icon(Icons.edit_outlined, color: p.ink.withValues(alpha: .4)),
      onTap: () => _editServerUrl(context),
    );
  }

  Widget _serverTokenRow(BuildContext context) {
    final p = AppPalette.of(context);
    final hasToken = widget.state.serverToken.isNotEmpty;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(Icons.key_outlined, color: p.amber),
      title: const Text('同步口令'),
      subtitle: Text(
        hasToken ? '已设置' : '未设置（服务器若开启鉴权则必需）',
        style: TextStyle(color: p.ink2, fontSize: 12),
      ),
      trailing: Icon(Icons.edit_outlined, color: p.ink.withValues(alpha: .4)),
      onTap: () => _editServerToken(context),
    );
  }

  Future<void> _editServerToken(BuildContext context) async {
    final controller = TextEditingController(text: widget.state.serverToken);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('设置同步口令'),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          decoration: const InputDecoration(
            hintText: '与服务器环境变量 SYNC_TOKEN 保持一致',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (result == null) return;
    await widget.state.setServerToken(result);
    if (context.mounted) {
      showAppToast(context, result.trim().isEmpty ? '已清除同步口令' : '已保存同步口令');
    }
  }

  Future<void> _editServerUrl(BuildContext context) async {
    final controller = TextEditingController(text: widget.state.serverUrl);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('设置服务器地址'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            hintText: 'http://你的IP:端口，如 http://1.2.3.4:9095',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (result == null) return;
    await widget.state.setServerUrl(result);
    if (context.mounted) {
      showAppToast(context, result.trim().isEmpty ? '已清除服务器地址' : '已保存服务器地址');
    }
  }

  String _lastSyncText(int? tsMs) {
    if (tsMs == null) return '从未同步';
    final t = DateTime.fromMillisecondsSinceEpoch(tsMs);
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '上次同步 $h:$m';
  }

  Widget _divider(AppPalette p) {
    return Divider(height: 1, thickness: 1, color: p.hairline, indent: 48);
  }
}

/// 编辑昵称 + 个签的输入弹层。
class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({required this.name, required this.signature});

  final String name;
  final String signature;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final TextEditingController _name;
  late final TextEditingController _sig;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.name);
    _sig = TextEditingController(text: widget.signature);
  }

  @override
  void dispose() {
    _name.dispose();
    _sig.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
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
            Text('编辑资料', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              autofocus: true,
              maxLength: 16,
              decoration: const InputDecoration(
                labelText: '昵称',
                hintText: '给自己起个名字',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sig,
              maxLength: 40,
              decoration: const InputDecoration(
                labelText: '个性签名',
                hintText: '一句话介绍自己，如「用脚步丈量世界」',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () =>
                    Navigator.of(context).pop([_name.text, _sig.text]),
                child: const Text('保存'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
