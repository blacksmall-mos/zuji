import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zuji/models/models.dart';
import 'package:zuji/sync/media_sync.dart';
import 'package:zuji/sync/sync_models.dart';

void main() {
  test('同步打包照片，跳过视频', () async {
    final dir = await Directory.systemTemp.createTemp('zuji-media');
    final photo = File('${dir.path}/a.jpg')..writeAsBytesSync([1, 2, 3, 4]);
    final video = File('${dir.path}/b.mp4')..writeAsBytesSync([9, 9, 9]);
    final snapshot = SyncSnapshot(
      deviceId: 'd',
      exportedAt: 1,
      stamps: const [],
      memories: [
        Memory(
          id: 'm',
          updatedAtMs: 1,
          title: '杭州',
          tag: '',
          meta: '',
          note: '',
          icon: MemoryIcon.postcard,
          media: [
            MediaItem(path: photo.path, kind: MediaKind.image, byteSize: 4),
            MediaItem(path: video.path, kind: MediaKind.video, byteSize: 3),
          ],
        ),
      ],
      coverColorId: 'navy',
      coverImagePath: null,
      coverUpdatedAtMs: 0,
    );
    final packed = await attachLocalMedia(snapshot);
    expect(packed.mediaFiles.containsKey(photo.path), isTrue);
    expect(packed.mediaFiles.containsKey(video.path), isFalse);
    expect(base64Decode(packed.mediaFiles[photo.path]!), [1, 2, 3, 4]);

    final foreign = packed.copyWith(
      memories: [
        packed.memories.first.copyWith(
          media: [
            MediaItem(
              path: '/other/phone/a.jpg',
              kind: MediaKind.image,
              byteSize: 4,
            ),
          ],
        ),
      ],
      mediaFiles: {'/other/phone/a.jpg': packed.mediaFiles[photo.path]!},
    );
    final local = await materializeMedia(foreign, root: dir);
    final saved = local.memories.first.media.first.path;
    expect(saved.startsWith(dir.path), isTrue);
    expect(File(saved).readAsBytesSync(), [1, 2, 3, 4]);
    expect(local.mediaFiles, isEmpty);
    await dir.delete(recursive: true);
  });
}
