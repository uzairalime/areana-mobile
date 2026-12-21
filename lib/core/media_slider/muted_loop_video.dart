import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'cache_image.dart';
import 'media_url.dart';

export 'media_url.dart';

/// Card clip. The photo stays underneath, so a failed video never blanks the card.
class MutedLoopVideo extends StatelessWidget {
  const MutedLoopVideo({super.key, required this.url, required this.fallback});

  final String url;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    return ActiveSlideVideo(
      url: url,
      active: true,
      muted: true,
      fallback: fallback,
    );
  }
}

/// Detail-carousel clip. Created only for the visible page, released when the page changes.
class ActiveSlideVideo extends StatefulWidget {
  const ActiveSlideVideo({
    super.key,
    required this.url,
    required this.active,
    required this.fallback,
    this.muted = true,
  });

  final String url;
  final bool active;
  final Widget fallback;

  /// Volume follows this flag. The carousel draws the mute control so it
  /// can sit above the page count instead of under it.
  final bool muted;

  @override
  State<ActiveSlideVideo> createState() => _ActiveSlideVideoState();
}

class _ActiveSlideVideoState extends State<ActiveSlideVideo> {
  VideoPlayerController? _controller;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    if (widget.active) _open();
  }

  @override
  void didUpdateWidget(ActiveSlideVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.url != oldWidget.url) {
      _close();
      if (widget.active) _open();
      return;
    }
    if (widget.active && !oldWidget.active) {
      _open();
    } else if (!widget.active && oldWidget.active) {
      _close();
      return;
    }
    if (widget.muted != oldWidget.muted) {
      _controller?.setVolume(widget.muted ? 0 : 1);
    }
  }

  Future<void> _open() async {
    if (_controller != null) return;
    final resolved = resolveMediaUrl(widget.url);
    if (resolved.isEmpty) return;
    final controller = VideoPlayerController.networkUrl(Uri.parse(resolved));
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(widget.muted ? 0 : 1);
      await controller.play();
      if (!mounted || !widget.active || _controller != controller) {
        await controller.dispose();
        if (_controller == controller) _controller = null;
        return;
      }
      final size = controller.value.size;
      if (size.width <= 0 || size.height <= 0) {
        await controller.dispose();
        if (mounted && _controller == controller) {
          setState(() => _controller = null);
        }
        return;
      }
      setState(() => _ready = true);
    } catch (_) {
      await controller.dispose();
      if (mounted && _controller == controller) {
        setState(() => _controller = null);
      }
    }
  }

  Future<void> _close() async {
    final controller = _controller;
    _controller = null;
    _ready = false;
    await controller?.dispose();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Stack(
      fit: .expand,
      children: [
        widget.fallback,
        if (_ready && controller != null)
          RepaintBoundary(
            child: FittedBox(
              fit: .cover,
              clipBehavior: .hardEdge,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: VideoPlayer(controller),
              ),
            ),
          ),
      ],
    );
  }
}

/// Photo, with the venue's first video played on top when there is one.
class VenueCover extends StatelessWidget {
  const VenueCover({
    super.key,
    required this.imageUrl,
    this.videoUrl = '',
    this.height,
    this.width,
    this.memCacheWidth,
    this.fallback,
  });

  final String imageUrl;
  final String videoUrl;
  final double? height;
  final double? width;
  final int? memCacheWidth;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final image = CacheImage(
      url: imageUrl,
      height: height,
      width: width,
      memCacheWidth: memCacheWidth,
      errorWidget: fallback,
    );
    if (videoUrl.trim().isEmpty) return image;
    return MutedLoopVideo(url: videoUrl, fallback: image);
  }
}
