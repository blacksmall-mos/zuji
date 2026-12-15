import 'dart:typed_data';

/// 从 MP4/MOV 里去掉定位盒子（`©xyz`、`loci`、`xyz `）。
/// 解析失败时返回 null，调用方应保留原文件。
/// 没有定位信息时返回原字节。
Uint8List? stripMp4Location(Uint8List data) {
  if (data.length < 16) return null;
  try {
    final boxes = _readBoxes(data, 0, data.length);
    var dropped = false;
    final out = _writeBoxes(boxes, () => dropped = true);
    if (!dropped) return data;
    return out;
  } catch (_) {
    return null;
  }
}

const int _loci = 0x6c6f6369;
const int _xyz = 0x78797a20;
const int _cxyz = 0xA978797A;
const int _meta = 0x6d657461;
const int _keys = 0x6b657973;
const int _ilst = 0x696c7374;

const _containers = <int>{
  0x6d6f6f76, // moov
  0x7472616b, // trak
  0x6d646961, // mdia
  0x6d696e66, // minf
  0x7374626c, // stbl
  0x64696e66, // dinf
  0x65647473, // edts
  0x75647461, // udta
  0x6d6f6f66, // moof
  0x74726166, // traf
  0x6d766578, // mvex
  _ilst,
};

class _Box {
  _Box.leaf(this.type, this.payload) : children = null, prefix = null;
  _Box.node(this.type, this.children, {this.prefix}) : payload = null;

  final int type;
  final Uint8List? payload;
  final Uint8List? prefix;
  List<_Box>? children;
}

List<_Box> _readBoxes(Uint8List data, int start, int end) {
  final view = ByteData.sublistView(data);
  final boxes = <_Box>[];
  var offset = start;
  while (offset + 8 <= end) {
    var size = view.getUint32(offset);
    final type = view.getUint32(offset + 4);
    var header = 8;
    if (size == 1) {
      if (offset + 16 > end) throw StateError('short largesize');
      final large = view.getUint64(offset + 8);
      if (large > end) throw StateError('largesize overflow');
      size = large;
      header = 16;
    } else if (size == 0) {
      size = end - offset;
    }
    if (size < header || offset + size > end) {
      throw StateError('bad box size');
    }
    final bodyStart = offset + header;
    final bodyEnd = offset + size;
    if (type == _meta && bodyEnd - bodyStart >= 4) {
      final prefix = Uint8List.sublistView(data, bodyStart, bodyStart + 4);
      boxes.add(
        _Box.node(
          type,
          _readBoxes(data, bodyStart + 4, bodyEnd),
          prefix: prefix,
        ),
      );
    } else if (_containers.contains(type)) {
      boxes.add(_Box.node(type, _readBoxes(data, bodyStart, bodyEnd)));
    } else {
      boxes.add(_Box.leaf(type, Uint8List.sublistView(data, bodyStart, bodyEnd)));
    }
    offset += size;
  }
  if (offset != end) throw StateError('trailing');
  return boxes;
}

bool _isLocationType(int type) =>
    type == _loci || type == _xyz || type == _cxyz;

List<_Box> _withoutLocation(List<_Box> boxes, void Function() mark) {
  final next = <_Box>[];
  for (final box in boxes) {
    if (_isLocationType(box.type)) {
      mark();
      continue;
    }
    if (box.children != null) {
      next.add(
        _Box.node(
          box.type,
          _withoutLocation(box.children!, mark),
          prefix: box.prefix,
        ),
      );
    } else {
      next.add(box);
    }
  }
  return _stripKeyIndex(next, mark);
}

List<_Box> _stripKeyIndex(List<_Box> boxes, void Function() mark) {
  final keysAt = boxes.indexWhere((b) => b.type == _keys);
  final ilstAt = boxes.indexWhere((b) => b.type == _ilst);
  if (keysAt < 0 || ilstAt < 0) return boxes;
  final payload = boxes[keysAt].payload;
  final names = payload == null ? null : _keyNames(payload);
  if (names == null) return boxes;
  final drop = <int>{};
  for (var i = 0; i < names.length; i++) {
    final n = names[i].toLowerCase();
    if (n.contains('location') || n.contains('iso6709') || n.contains('gps')) {
      drop.add(i + 1);
    }
  }
  if (drop.isEmpty) return boxes;
  mark();
  final kept = <int>[];
  for (var i = 1; i <= names.length; i++) {
    if (!drop.contains(i)) kept.add(i);
  }
  final remap = <int, int>{};
  for (var i = 0; i < kept.length; i++) {
    remap[kept[i]] = i + 1;
  }
  final out = [...boxes];
  out[keysAt] = _Box.leaf(_keys, _rewriteKeys(payload!, drop));
  final ilst = boxes[ilstAt];
  final children = <_Box>[];
  for (final child in ilst.children ?? const <_Box>[]) {
    final mapped = remap[child.type];
    if (mapped == null) continue;
    children.add(
      child.children != null
          ? _Box.node(mapped, child.children, prefix: child.prefix)
          : _Box.leaf(mapped, child.payload ?? Uint8List(0)),
    );
  }
  out[ilstAt] = _Box.node(_ilst, children);
  return out;
}

List<String>? _keyNames(Uint8List payload) {
  if (payload.length < 8) return null;
  final view = ByteData.sublistView(payload);
  final count = view.getUint32(4);
  final names = <String>[];
  var offset = 8;
  for (var i = 0; i < count; i++) {
    if (offset + 8 > payload.length) return null;
    final size = view.getUint32(offset);
    if (size < 8 || offset + size > payload.length) return null;
    names.add(String.fromCharCodes(payload.sublist(offset + 8, offset + size)));
    offset += size;
  }
  return names;
}

Uint8List _rewriteKeys(Uint8List payload, Set<int> drop) {
  final view = ByteData.sublistView(payload);
  final count = view.getUint32(4);
  final builder = BytesBuilder();
  builder.add(payload.sublist(0, 4));
  final countBytes = Uint8List(4);
  ByteData.sublistView(countBytes).setUint32(0, count - drop.length);
  builder.add(countBytes);
  var offset = 8;
  for (var i = 1; i <= count; i++) {
    final size = view.getUint32(offset);
    if (!drop.contains(i)) {
      builder.add(payload.sublist(offset, offset + size));
    }
    offset += size;
  }
  return builder.toBytes();
}

Uint8List _writeBoxes(List<_Box> boxes, void Function() mark) {
  return _emit(_withoutLocation(boxes, mark));
}

Uint8List _emit(List<_Box> boxes) {
  final builder = BytesBuilder(copy: false);
  for (final box in boxes) {
    final body = BytesBuilder(copy: false);
    if (box.prefix != null) body.add(box.prefix!);
    if (box.children != null) {
      body.add(_emit(box.children!));
    } else if (box.payload != null) {
      body.add(box.payload!);
    }
    final bytes = body.toBytes();
    if (bytes.length + 8 > 0xffffffff) {
      throw StateError('box too large');
    }
    final header = Uint8List(8);
    final view = ByteData.sublistView(header);
    view.setUint32(0, bytes.length + 8);
    view.setUint32(4, box.type);
    builder.add(header);
    builder.add(bytes);
  }
  return builder.toBytes();
}
