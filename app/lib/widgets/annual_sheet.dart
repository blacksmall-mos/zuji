import 'package:flutter/material.dart';

import '../state/app_state.dart';
import '../theme/colors.dart';
import 'annual_report.dart';
import 'stamp.dart';

/// 年度集章回顾：按年份分组的印章墙。
class AnnualSheet {
  static Future<void> show(BuildContext context, AppState state) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AnnualSheet(state: state),
    );
  }
}

class _AnnualSheet extends StatelessWidget {
  const _AnnualSheet({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final groups = state.yearGroups;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      decoration: BoxDecoration(
        color: p.paper2,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: SafeArea(
        top: false,
        child: Column(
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
                  '年度集章回顾',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Spacer(),
                Text(
                  '共 ${state.stamps.length} 枚',
                  style: TextStyle(color: p.ink2),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: ListView(
                children: [
                  for (final g in groups) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 18, bottom: 12),
                      child: Row(
                        children: [
                          Text(
                            '${g.key} 年',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${g.value.length} 枚',
                            style: TextStyle(color: p.ink2, fontSize: 13),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () =>
                                AnnualReportSheet.show(context, state, g.key),
                            icon: const Icon(Icons.ios_share, size: 16),
                            label: const Text('年度报告'),
                          ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final s in g.value) StampView(stamp: s, size: 64),
                      ],
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
