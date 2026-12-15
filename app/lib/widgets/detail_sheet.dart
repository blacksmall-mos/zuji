import 'package:flutter/material.dart';

import '../theme/colors.dart';

/// 通用详情底部弹层（明信片 / 主题图鉴 / 心愿单共用）。
class DetailSheet extends StatelessWidget {
  const DetailSheet({
    super.key,
    required this.title,
    this.hero,
    this.tag,
    this.meta,
    this.note,
    this.places,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final Widget? hero;
  final String? tag;
  final String? meta;
  final String? note;
  final List<String>? places;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  static Future<void> show(
    BuildContext context, {
    required String title,
    Widget? hero,
    String? tag,
    String? meta,
    String? note,
    List<String>? places,
    String? actionLabel,
    VoidCallback? onAction,
    String? secondaryLabel,
    VoidCallback? onSecondary,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DetailSheet(
        title: title,
        hero: hero,
        tag: tag,
        meta: meta,
        note: note,
        places: places,
        actionLabel: actionLabel,
        onAction: onAction,
        secondaryLabel: secondaryLabel,
        onSecondary: onSecondary,
      ),
    );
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
              if (hero != null) ...[const SizedBox(height: 16), hero!],
              const SizedBox(height: 16),
              if (tag != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.fill,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    tag!,
                    style: TextStyle(
                      color: p.amber,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              if (meta != null) ...[
                const SizedBox(height: 6),
                Text(meta!, style: TextStyle(color: p.ink2)),
              ],
              if (note != null) ...[
                const SizedBox(height: 12),
                Text(
                  note!,
                  style: TextStyle(color: p.ink, fontSize: 15, height: 1.55),
                ),
              ],
              if (places != null) ...[
                const SizedBox(height: 14),
                for (final place in places!)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Icon(Icons.place_outlined, color: p.amber, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(place, style: const TextStyle(fontSize: 15)),
                        ),
                      ],
                    ),
                  ),
              ],
              if (actionLabel != null) ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
                ),
              ],
              if (secondaryLabel != null) ...[
                if (actionLabel == null) const SizedBox(height: 20),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: onSecondary,
                    child: Text(secondaryLabel!),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
