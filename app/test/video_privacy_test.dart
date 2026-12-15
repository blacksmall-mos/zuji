import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zuji/utils/video_privacy.dart';

void main() {
  test('去掉 udta 里的定位盒子并保留画面数据', () {
    final clean = _box(0x6d766864, [1, 2, 3, 4]);
    final located = _box(0xA978797A, [0x2b, 0x33, 0x31]);
    final file = _concat([
      _box(0x66747970, [0x69, 0x73, 0x6f, 0x6d]),
      _box(0x6d6f6f76, _concat([clean, _box(0x75647461, located)])),
    ]);
    final stripped = stripMp4Location(file);
    expect(stripped, isNotNull);
    expect(_containsType(stripped!, 0xA978797A), isFalse);
    expect(_containsType(stripped, 0x6d766864), isTrue);
    expect(_containsType(stripped, 0x66747970), isTrue);
  });

  test('没有定位信息时保持原字节', () {
    final file = _box(0x66747970, [0x69, 0x73, 0x6f, 0x6d, 0, 0, 0, 0]);
    expect(identical(stripMp4Location(file), file), isTrue);
  });

  test('损坏的文件不改写', () {
    expect(stripMp4Location(Uint8List.fromList([1, 2, 3, 4, 5, 6, 7, 8])), isNull);
  });
}

Uint8List _box(int type, List<int> payload) {
  final body = Uint8List.fromList(payload);
  final header = Uint8List(8);
  final view = ByteData.sublistView(header);
  view.setUint32(0, 8 + body.length);
  view.setUint32(4, type);
  return Uint8List.fromList([...header, ...body]);
}

Uint8List _concat(List<Uint8List> parts) =>
    Uint8List.fromList([for (final p in parts) ...p]);

bool _containsType(Uint8List data, int type) {
  final view = ByteData.sublistView(data);
  for (var i = 0; i + 4 <= data.length; i++) {
    if (view.getUint32(i) == type) return true;
  }
  return false;
}
