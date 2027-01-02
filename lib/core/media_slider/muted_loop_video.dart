import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../extensions/extensions.dart';
import '../widgets/app_shimmer.dart';
import 'cache_image.dart';
import 'media_url.dart';
import 'video_cache.dart';

export 'media_url.dart';

/// Full-bleed shimmer used while a detail clip is still opening.
class VideoLoadShimmer extends StatelessWidget {
  const VideoLoadShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return const ShimmerBox(
      width: double.infinity,
      height: double.infinity,
      radius: 0,
    ).shimmer();
  }
}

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
    this.placeholder,
    this.muted = true,
  });

  final String url;
  final bool active;
  final Widget fallback;

  /// Shown while the clip is opening. Detail uses [VideoLoadShimmer].
  /// Cards leave this null so the photo stays visible.
  final Widget? placeholder;

  /// Volume follows this flag. The carousel draws the mute control so it
  /// can sit above the page count instead of under it.
  final bool muted;

  @override
  State<ActiveSlideVideo> createState() => _ActiveSlideVideoState();
}

class _ActiveSlideVideoState extends State<ActiveSlideVideo> {
  VideoPlayerController? _controller;
  var _initialized = false;
  var _ready = false;
  var _failed = false;
  var _awaitingFrame = false;
  var _skippingLeadIn = false;
  var _opening = false;
  var _generation = 0;

  /// Venue clips often start on a black frame. Skip it so the hero never
  /// flashes black after the shimmer.
  static const _leadIn = Duration(milliseconds: 80);

  @override
  void initState() {
    super.initState();
    if (widget.active) unawaited(_open());
  }

  @override
  void didUpdateWidget(ActiveSlideVideo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.url != oldWidget.url) {
      unawaited(_reopen());
      return;
    }
    if (widget.active && !oldWidget.active) {
      unawaited(_open());
    } else if (!widget.active && oldWidget.active) {
      unawaited(_close());
      return;
    }
    if (widget.muted != oldWidget.muted) {
      _controller?.setVolume(widget.muted ? 0 : 1);
    }
  }

  Future<void> _reopen() async {
    await _close();
    if (widget.active) await _open();
  }

  Future<void> _open() async {
    if (_opening || _controller != null) return;
    final resolved = resolveMediaUrl(widget.url);
    if (resolved.isEmpty) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    _failed = false;
    final generation = ++_generation;
    _opening = true;
    VideoPlayerController? controller;
    try {
      controller = await VideoCache.controllerFor(resolved);
      if (!_stillOpening(generation)) {
        await controller.dispose();
        return;
      }
      _controller = controller;
      controller.addListener(_onTick);
      try {
        await controller.initialize();
      } catch (_) {
        if (controller.dataSourceType == DataSourceType.file) {
          await _dropController(controller);
          controller = VideoCache.networkController(resolved);
          if (!_stillOpening(generation)) {
            await controller.dispose();
            return;
          }
          _controller = controller;
          controller.addListener(_onTick);
          await controller.initialize();
        } else {
          rethrow;
        }
      }
      await controller.setLooping(true);
      await controller.setVolume(widget.muted ? 0 : 1);
      if (controller.value.duration > const Duration(milliseconds: 200)) {
        await controller.seekTo(_leadIn);
      }
      await controller.play();
      if (!_stillOpening(generation) || _controller != controller) {
        await _dropController(controller);
        return;
      }
      final size = controller.value.size;
      if (size.width <= 0 || size.height <= 0) {
        await _dropController(controller);
        if (mounted && generation == _generation) {
          setState(() => _failed = true);
        }
        return;
      }
      if (mounted) setState(() => _initialized = true);
      _onTick();
      if (controller.dataSourceType == DataSourceType.network) {
        unawaited(VideoCache.prefetch(resolved));
      }
    } catch (_) {
      if (controller != null) await _dropController(controller);
      if (mounted && generation == _generation) {
        setState(() => _failed = true);
      }
    } finally {
      if (generation == _generation) _opening = false;
    }
  }

  bool _stillOpening(int generation) {
    return mounted && widget.active && generation == _generation;
  }

  void _onTick() {
    final controller = _controller;
    if (controller == null || !mounted) return;
    final value = controller.value;
    if (value.hasError) {
      unawaited(_fail());
      return;
    }
    if (_ready &&
        !_skippingLeadIn &&
        value.isPlaying &&
        value.duration > const Duration(milliseconds: 200) &&
        value.position < const Duration(milliseconds: 30)) {
      _skippingLeadIn = true;
      unawaited(
        controller.seekTo(_leadIn).whenComplete(() {
          _skippingLeadIn = false;
        }),
      );
      return;
    }
    if (_ready) return;
    if (!_initialized || !value.isInitialized || !value.isPlaying) return;
    if (value.size.width <= 0 || value.size.height <= 0) return;
    if (value.duration > const Duration(milliseconds: 200) &&
        value.position < const Duration(milliseconds: 40)) {
      return;
    }
    if (_awaitingFrame) return;
    _awaitingFrame = true;
    // Keep the shimmer up until a frame can paint. Opacity 0 lets the
    // texture decode without covering the hero with a blank rectangle.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _controller != controller || _ready) return;
      setState(() => _ready = true);
    });
  }

  Future<void> _dropController(VideoPlayerController controller) async {
    controller.removeListener(_onTick);
    if (_controller == controller) {
      _controller = null;
      _initialized = false;
      _ready = false;
      _awaitingFrame = false;
      _skippingLeadIn = false;
    }
    await controller.dispose();
    if (mounted) setState(() {});
  }

  Future<void> _fail() async {
    await _close();
    if (mounted) setState(() => _failed = true);
  }

  Future<void> _close() async {
    _generation++;
    _opening = false;
    final controller = _controller;
    _controller = null;
    _initialized = false;
    _ready = false;
    _failed = false;
    _awaitingFrame = false;
    _skippingLeadIn = false;
    if (controller != null) {
      controller.removeListener(_onTick);
      await controller.dispose();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _generation++;
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final showPlayer =
        _initialized && controller != null && controller.value.isInitialized;
    final waiting = widget.active && !_ready && !_failed;
    return Stack(
      fit: .expand,
      children: [
        if (waiting) widget.placeholder ?? widget.fallback else widget.fallback,
        if (showPlayer)
          AnimatedOpacity(
            opacity: _ready ? 1 : 0,
            duration: const Duration(milliseconds: 180),
            child: _SharpVideo(controller: controller),
          ),
      ],
    );
  }
}

/// Sizes the player to the hero cover box so the texture is rendered at
/// the on-screen size instead of being stretched from a smaller frame.
class _SharpVideo extends StatelessWidget {
  const _SharpVideo({required this.controller});

  final VideoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    final video = controller.value.size;
    if (video.width <= 0 || video.height <= 0) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxW = constraints.maxWidth;
        final boxH = constraints.maxHeight;
        if (!boxW.isFinite || !boxH.isFinite || boxW <= 0 || boxH <= 0) {
          return VideoPlayer(controller);
        }
        final scale = math.max(boxW / video.width, boxH / video.height);
        final width = video.width * scale;
        final height = video.height * scale;
        return ClipRect(
          child: OverflowBox(
            minWidth: width,
            maxWidth: width,
            minHeight: height,
            maxHeight: height,
            child: SizedBox(
              width: width,
              height: height,
              child: VideoPlayer(controller),
            ),
          ),
        );
      },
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
