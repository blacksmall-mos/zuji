import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/colors.dart';

/// 草稿箱底部弹层：列出全部草稿，支持载入（tap）与删除。
class DraftBoxSheet {
  const DraftBoxSheet._();

  /// 返回用户选中的草稿（供载入）；直接关闭返回 null。
  static Future<CheckinDraft?> show(BuildContext context, AppState state) {
    return showModalBottomSheet<CheckinDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DraftBox(state: state),
    );
  }
}

class _DraftBox extends StatefulWidget {
  const _DraftBox({required this.state});

  final AppState state;

  @override
  State<_DraftBox> createState() => _DraftBoxState();
}

class _DraftBoxState extends State<_DraftBox> {
  List<CheckinDraft>? _drafts;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final list = await widget.state.loadDrafts();
    if (!mounted) return;
    setState(() => _drafts = list);
  }

  String _fmt(int ms) {
    if (ms <= 0) return '';
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    final hm =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    if (t.year == now.year && t.month == now.month && t.day == now.day) {
      return '今天 $hm';
    }
    return '${t.month}月${t.day}日 $hm';
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.paper2,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.72,
          ),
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
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    '草稿箱',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const Spacer(),
                  if (_drafts != null && _drafts!.isNotEmpty)
                    Text(
                      '${_drafts!.length} 条',
                      style: TextStyle(color: p.ink2, fontSize: 13),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Flexible(child: _body(context, p)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppPalette p) {
    final drafts = _drafts;
    if (drafts == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (drafts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inbox_outlined, size: 40, color: p.ink3),
              const SizedBox(height: 12),
              Text('还没有草稿', style: TextStyle(color: p.ink2)),
              const SizedBox(height: 4),
              Text(
                '打卡时点「存草稿」就会出现在这里',
                style: TextStyle(color: p.ink3, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      itemCount: drafts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final d = drafts[i];
        final title = d.loc.isEmpty ? '未命名草稿' : d.loc;
        final parts = <String>[
          if (d.media.isNotEmpty) '${d.media.length} 张照片',
          if (d.savedAtMs > 0) _fmt(d.savedAtMs),
        ];
        return Container(
          decoration: BoxDecoration(
            color: p.glassFill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.glassBorder),
          ),
          child: ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            leading: const Icon(Icons.note_alt_outlined),
            title: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            subtitle: parts.isEmpty
                ? null
                : Text(
                    parts.join(' · '),
                    style: TextStyle(color: p.ink2, fontSize: 12),
                  ),
            trailing: IconButton(
              icon: Icon(Icons.delete_outline, color: p.ink3),
              tooltip: '删除',
              onPressed: () => _delete(d),
            ),
            onTap: () => Navigator.of(context).pop(d),
          ),
        );
      },
    );
  }

  Future<void> _delete(CheckinDraft d) async {
    await widget.state.deleteDraft(d.id);
    await _reload();
  }
}
