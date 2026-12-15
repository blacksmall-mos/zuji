import '../state/app_state.dart';
import 'sync_backend.dart';
import 'sync_models.dart';

/// 云同步服务：pull → merge（last-write-wins）→ push → apply。
class SyncService {
  SyncService({required this.state, required this.backend});

  final AppState state;
  final SyncBackend backend;

  Future<SyncReport> sync() async {
    final local = state.toSnapshot();
    final server = await backend.pull() ?? SyncSnapshot.empty();

    final merged = SyncSnapshot.merge(local, server);

    // 统计从服务端新拉到的数据（用于提示）。
    final localStampIds = local.stamps.map((e) => e.id).toSet();
    final localMemoryIds = local.memories.map((e) => e.id).toSet();
    final pulledStamps =
        merged.stamps.where((e) => !localStampIds.contains(e.id)).length;
    final pulledMemories =
        merged.memories.where((e) => !localMemoryIds.contains(e.id)).length;
    final localIds = {...localStampIds, ...localMemoryIds};
    final pulledDeleted = merged.deletedAt.entries
        .where(
          (e) =>
              localIds.contains(e.key) &&
              (local.deletedAt[e.key] ?? 0) < e.value,
        )
        .length;

    await backend.push(merged);
    await state.applySnapshot(merged);
    await state.markSynced(DateTime.now().millisecondsSinceEpoch);

    return SyncReport(
      stampCount: merged.stamps.length,
      memoryCount: merged.memories.length,
      pulledStamps: pulledStamps,
      pulledMemories: pulledMemories,
      pulledDeleted: pulledDeleted,
    );
  }
}
