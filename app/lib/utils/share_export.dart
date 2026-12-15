import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const _exportChannel = MethodChannel('zuji/export');

/// 限制二维码文本的 UTF-8 字节数，避免在小尺寸上画不出来。
String limitQrText(String text, {int maxBytes = 80}) {
  final bytes = utf8.encode(text);
  if (bytes.length <= maxBytes) return text;
  const ellipsis = '…';
  final room = maxBytes - utf8.encode(ellipsis).length;
  var end = room < 0 ? 0 : room;
  while (end > 0 && (bytes[end] & 0xC0) == 0x80) {
    end--;
  }
  return '${utf8.decode(bytes.sublist(0, end))}…';
}

/// 把一个 [RepaintBoundary] 渲染成 PNG 并保存到相册（Pictures/足迹）。
/// 成功返回 true；未找到边界或保存失败返回 false。
Future<bool> saveBoundaryToGallery(
  GlobalKey boundaryKey, {
  String prefix = 'zuji',
}) async {
  try {
    final boundary =
        boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (data == null) return false;
    final bytes = data.buffer.asUint8List();
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}${Platform.pathSeparator}${prefix}_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(bytes);
    final ok = await _exportChannel.invokeMethod<bool>(
      'saveImage',
      {'path': file.path},
    );
    try {
      await file.delete();
    } catch (_) {}
    return ok == true;
  } catch (_) {
    return false;
  }
}
