import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../models/models.dart';
import '../theme/colors.dart';

/// 全屏翻页浏览照片，并播放视频。
class PhotoGalleryPage extends StatefulWidget {
  const PhotoGalleryPage({
    super.key,
    required this.items,
    this.initialIndex = 0,
    this.title,
  });

  final List<MediaItem> items;
  final int initialIndex;
  final String? title;

  static Future<void> open(
    BuildContext context, {
    required List<MediaItem> items,
    int initialIndex = 0,
    String? title,
  }) {
    if (items.isEmpty) return Future.value();
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PhotoGalleryPage(
          items: items,
          initialIndex: initialIndex.clamp(0, items.length - 1),
          title: title,
        ),
      ),
    );
  }

  /// 兼容旧调用：纯路径列表按扩展名推断类型。
  static Future<void> openPaths(
    BuildContext context, {
    required List<String> paths,
    int initialIndex = 0,
    String? title,
  }) {
    return open(
      context,
      items: paths.map(MediaItem.fromPath).toList(),
      initialIndex: initialIndex,
      title: title,
    );
  }

  @override
  State<PhotoGalleryPage> createState() => _PhotoGalleryPageState();
}

class _PhotoGalleryPageState extends State<PhotoGalleryPage> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: _index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.items.length;
    final current = widget.items[_index];
    final kindLabel = current.isVideo ? '视频' : '照片';
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text(
          widget.title == null
              ? '$kindLabel ${_index + 1} / $total'
              : '${widget.title} · ${_index + 1}/$total',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: total,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (context, i) {
          final item = widget.items[i];
          if (item.isVideo) {
            return _VideoSlide(
              key: ValueKey('video-${item.path}'),
              path: item.path,
              active: i == _index,
            );
          }
          final file = File(item.path);
          return InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Center(
              child: file.existsSync()
                  ? Image.file(file, cacheWidth: 1600, fit: BoxFit.contain)
                  : const _MissingMedia(label: '照片找不到了'),
            ),
          );
        },
      ),
    );
  }
}

class _MissingMedia extends StatelessWidget {
  const _MissingMedia({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.broken_image_outlined, color: p.ink3, size: 48),
        const SizedBox(height: 12),
        Text(label, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }
}

class _VideoSlide extends StatefulWidget {
  const _VideoSlide({
    super.key,
    required this.path,
    required this.active,
  });

  final String path;
  final bool active;

  @override
  State<_VideoSlide> createState() => _VideoSlideState();
}

class _VideoSlideState extends State<_VideoSlide> {
  VideoPlayerController? _controller;
  String? _error;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void didUpdateWidget(covariant _VideoSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.active) {
      _controller?.pause();
    }
  }

  Future<void> _init() async {
    final file = File(widget.path);
    if (!file.existsSync()) {
      setState(() => _error = '视频找不到了');
      return;
    }
    final c = VideoPlayerController.file(file);
    try {
      await c.initialize();
      c.setLooping(true);
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _controller = c;
        _ready = true;
      });
      if (widget.active) await c.play();
    } catch (e) {
      await c.dispose();
      if (mounted) setState(() => _error = '无法播放这段视频');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _toggle() {
    final c = _controller;
    if (c == null || !_ready) return;
    setState(() {
      if (c.value.isPlaying) {
        c.pause();
      } else {
        c.play();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return Center(child: _MissingMedia(label: _error!));
    final c = _controller;
    if (!_ready || c == null) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white70),
      );
    }
    return GestureDetector(
      onTap: _toggle,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: c.value.aspectRatio == 0 ? 16 / 9 : c.value.aspectRatio,
              child: VideoPlayer(c),
            ),
          ),
          if (!c.value.isPlaying)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .45),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.play_arrow, color: Colors.white, size: 42),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 28,
            child: VideoProgressIndicator(
              c,
              allowScrubbing: true,
              colors: const VideoProgressColors(
                playedColor: Color(0xFFC9A14A),
                bufferedColor: Colors.white24,
                backgroundColor: Colors.white12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
