import '../state/app_state.dart';
import 'media_sync.dart';
import 'sync_backend.dart';
import 'sync_models.dart';

/// 云同步服务：pull → merge（last-write-wins）→ push → apply。
class SyncService {
  SyncService({required this.state, required this.backend});

  final AppState state;
  final SyncBackend backend;

  Future<SyncReport> sync() async {
    final local = await attachLocalMedia(state.toSnapshot());
    final server = await backend.pull() ?? SyncSnapshot.empty();

    final merged = SyncSnapshot.merge(local, server);

    // 统计从服务端新拉到的数据（用于提示）。
    final localStampIds = local.stamps.map((e) => e.id).toSet();
    final localMemoryIds = local.memories.map((e) => e.id).toSet();
    final localWishIds = local.wishlist.map((e) => e.id).toSet();
    final localColIds = local.collections.map((e) => e.id).toSet();
    final localReceiptIds = local.receipts.map((e) => e.id).toSet();
    final localTripNames = local.trips.map((e) => e.name).toSet();
    final pulledStamps =
        merged.stamps.where((e) => !localStampIds.contains(e.id)).length;
    final pulledMemories =
        merged.memories.where((e) => !localMemoryIds.contains(e.id)).length;
    final pulledWishlist =
        merged.wishlist.where((e) => !localWishIds.contains(e.id)).length;
    final pulledCollections =
        merged.collections.where((e) => !localColIds.contains(e.id)).length;
    final pulledReceipts =
        merged.receipts.where((e) => !localReceiptIds.contains(e.id)).length;
    final pulledTrips = merged.trips
        .where((e) => !localTripNames.contains(e.name))
        .length;
    final profilePulled =
        merged.profileUpdatedAtMs > local.profileUpdatedAtMs ||
            (merged.profileUpdatedAtMs == local.profileUpdatedAtMs &&
                (merged.profileName != local.profileName ||
                    merged.profileSignature != local.profileSignature ||
                    merged.avatarPath != local.avatarPath));
    final localIds = {
      ...localStampIds,
      ...localMemoryIds,
      ...localWishIds,
      ...localColIds,
      ...localReceiptIds,
    };
    final pulledDeleted = merged.deletedAt.entries
        .where(
          (e) =>
              localIds.contains(e.key) &&
              (local.deletedAt[e.key] ?? 0) < e.value,
        )
        .length;

    await backend.push(merged);
    final ready = await materializeMedia(merged);
    await state.applySnapshot(ready);
    await state.markSynced(DateTime.now().millisecondsSinceEpoch);

    return SyncReport(
      stampCount: merged.stamps.length,
      memoryCount: merged.memories.length,
      pulledStamps: pulledStamps,
      pulledMemories: pulledMemories,
      pulledDeleted: pulledDeleted,
      pulledWishlist: pulledWishlist,
      pulledCollections: pulledCollections,
      pulledReceipts: pulledReceipts,
      pulledTrips: pulledTrips,
      profilePulled: profilePulled,
    );
  }
}
