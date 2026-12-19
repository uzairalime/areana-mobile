import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../extensions/extensions.dart';
import '../utils/app_haptics.dart';
import 'cache_image.dart';
import 'muted_loop_video.dart';

class MediaSlide {
  const MediaSlide({required this.url, required this.isVideo});

  final String url;
  final bool isVideo;
}

/// ReelStay-style image carousel: preload, index badge, fullscreen on tap.
class CustomImageCarousel extends StatefulWidget {
  const CustomImageCarousel({
    super.key,
    required this.urls,
    this.videoUrls = const [],
    this.height = 320,
    this.radius,
    this.showActions = true,
    this.onBack,
    this.topRight,
    this.bottomLeft,
    this.fallback,
    this.heroTagPrefix = 'media',
  });

  final List<String> urls;

  /// Played before [urls]. Never passed to the image cache.
  final List<String> videoUrls;
  final double height;
  final BorderRadius? radius;
  final bool showActions;
  final VoidCallback? onBack;
  final Widget? topRight;
  final Widget? bottomLeft;
  final Widget? fallback;
  final String heroTagPrefix;

  @override
  State<CustomImageCarousel> createState() => _CustomImageCarouselState();
}

class _CustomImageCarouselState extends State<CustomImageCarousel> {
  final _currentIndex = ValueNotifier<int>(0);
  static const _preloadCount = 3;
  var _muted = true;

  List<MediaSlide> get _slides {
    final videos = widget.videoUrls
        .where((u) => u.trim().isNotEmpty)
        .map((u) => MediaSlide(url: u.trim(), isVideo: true));
    final images = widget.urls
        .where((u) => u.trim().isNotEmpty)
        .map((u) => MediaSlide(url: u.trim(), isVideo: false));
    return [...videos, ...images];
  }

  int get _total {
    if (_slides.isNotEmpty) return _slides.length;
    return widget.fallback == null ? 0 : 1;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _preloadImages(1);
    });
  }

  @override
  void dispose() {
    _currentIndex.dispose();
    super.dispose();
  }

  void _preloadImages(int fromIndex) {
    final items = _slides;
    if (items.isEmpty) return;
    final end = (fromIndex + _preloadCount).clamp(0, items.length);
    for (var i = fromIndex; i < end; i++) {
      if (items[i].isVideo) continue;
      precacheImage(
        CachedNetworkImageProvider(items[i].url),
        context,
        onError: (_, _) {},
      );
    }
  }

  Future<void> _openFullscreen(int index) async {
    if (_slides.isEmpty) return;
    AppHaptics.selection();
    final muted = await Navigator.of(context).push<bool>(
      PageRouteBuilder<bool>(
        opaque: false,
        barrierDismissible: true,
        pageBuilder: (_, _, _) => MediaSlideView(
          slides: _slides,
          initialIndex: index,
          initialMuted: _muted,
          heroTagPrefix: widget.heroTagPrefix,
          fallback: widget.fallback,
        ),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
    if (!mounted || muted == null || muted == _muted) return;
    setState(() => _muted = muted);
  }

  void _toggleMute() {
    AppHaptics.selection();
    setState(() => _muted = !_muted);
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.radius;
    final total = _total;
    if (total == 0) return SizedBox(height: widget.height);

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (context.screenSize.width * dpr).round();
    final posterUrl = widget.urls.cast<String?>().firstWhere(
      (url) => url != null && url.trim().isNotEmpty,
      orElse: () => '',
    );

    Widget body = SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        fit: .expand,
        children: [
          if (_slides.isEmpty)
            widget.fallback!
          else
            PageView.builder(
              itemCount: _slides.length,
              onPageChanged: (index) {
                _currentIndex.value = index;
                _preloadImages(index + 1);
                setState(() {});
              },
              itemBuilder: (context, index) {
                final slide = _slides[index];
                if (slide.isVideo) {
                  return ActiveSlideVideo(
                    url: slide.url,
                    active: _currentIndex.value == index,
                    muted: _muted,
                    fallback: CacheImage(
                      url: posterUrl ?? '',
                      height: widget.height,
                      width: double.infinity,
                      memCacheWidth: cacheWidth,
                      errorWidget: widget.fallback,
                    ),
                  ).onTap(() {
                    _openFullscreen(index);
                  });
                }
                final tag = '${widget.heroTagPrefix}-$index';
                return Hero(
                  tag: tag,
                  child: Material(
                    type: .transparency,
                    child:
                        CacheImage(
                          url: slide.url,
                          height: widget.height,
                          width: double.infinity,
                          memCacheWidth: cacheWidth,
                          errorWidget: widget.fallback,
                        ).onTap(() {
                          _openFullscreen(index);
                        }),
                  ),
                );
              },
            ),
          if (widget.showActions)
            Positioned(
              top: 0,
              left: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const .only(left: 15, top: 8),
                  child:
                      DecoratedBox(
                        decoration: const BoxDecoration(
                          color: Colors.black45,
                          shape: .circle,
                        ),
                        child: const Padding(
                          padding: .all(10),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ).onTap(() {
                        AppHaptics.selection();
                        if (widget.onBack != null) {
                          widget.onBack!();
                        } else if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                      }),
                ),
              ),
            ),
          if (widget.topRight != null)
            Positioned(
              top: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const .only(right: 15, top: 8),
                  child: widget.topRight,
                ),
              ),
            ),
          if (widget.bottomLeft != null)
            Positioned(
              left: 16,
              bottom: 16,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width - 120,
                ),
                child: widget.bottomLeft!,
              ),
            ),
          Positioned(
            bottom: 15,
            right: 15,
            child: ValueListenableBuilder<int>(
              valueListenable: _currentIndex,
              builder: (_, currentIndex, _) {
                final onVideo =
                    currentIndex >= 0 &&
                    currentIndex < _slides.length &&
                    _slides[currentIndex].isVideo;
                if (!onVideo && total <= 1) return const SizedBox.shrink();
                return Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .end,
                  children: [
                    if (onVideo) ...[
                      _MuteButton(muted: _muted, onTap: _toggleMute),
                      if (total > 1) 8.h,
                    ],
                    if (total > 1)
                      _SlideDots(index: currentIndex, total: total),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );

    if (radius != null) {
      body = ClipRRect(borderRadius: radius, child: body);
    }
    return body;
  }
}

/// Fullscreen image gallery (ReelStay [MediaSlideView] image path).
class MediaSlideView extends StatefulWidget {
  const MediaSlideView({
    super.key,
    required this.slides,
    required this.initialIndex,
    this.initialMuted = true,
    this.heroTagPrefix = 'media',
    this.fallback,
  });

  final List<MediaSlide> slides;
  final int initialIndex;
  final bool initialMuted;
  final String heroTagPrefix;
  final Widget? fallback;

  @override
  State<MediaSlideView> createState() => _MediaSlideViewState();
}

class _MediaSlideViewState extends State<MediaSlideView> {
  late final PageController _pageController;
  late final ValueNotifier<int> _currentIndex;
  late bool _muted;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialIndex);
    _currentIndex = ValueNotifier(widget.initialIndex);
    _muted = widget.initialMuted;
  }

  void _close() => Navigator.of(context).pop(_muted);

  void _toggleMute() {
    AppHaptics.selection();
    setState(() => _muted = !_muted);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _currentIndex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.slides.length;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _close();
      },
      child: Scaffold(
        backgroundColor: Colors.black.withValues(alpha: 0.92),
        body: Stack(
          fit: .expand,
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: total,
              onPageChanged: (i) {
                _currentIndex.value = i;
                setState(() {});
              },
              itemBuilder: (context, index) {
                final slide = widget.slides[index];
                if (slide.isVideo) {
                  return ActiveSlideVideo(
                    url: slide.url,
                    active: _currentIndex.value == index,
                    muted: _muted,
                    fallback:
                        widget.fallback ??
                        const ColoredBox(color: Colors.black),
                  );
                }
                final tag = '${widget.heroTagPrefix}-$index';
                return InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Hero(
                    tag: tag,
                    child: CacheImage(
                      url: slide.url,
                      height: double.infinity,
                      width: double.infinity,
                      fit: .contain,
                    ),
                  ).center(),
                );
              },
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 10,
              left: 10,
              right: 10,
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: .circle,
                    ),
                    child: const Padding(
                      padding: .all(10),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ).onTap(() {
                    AppHaptics.selection();
                    _close();
                  }),
                  const Spacer(),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const .symmetric(horizontal: 12, vertical: 6),
                      child: ValueListenableBuilder<int>(
                        valueListenable: _currentIndex,
                        builder: (_, value, _) {
                          final invalid = value < 0 || total == 0;
                          return Text(
                            invalid ? '0 / 0' : '${value + 1} / $total',
                            style: context.textTheme.labelLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: .w700,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: ValueListenableBuilder<int>(
                      valueListenable: _currentIndex,
                      builder: (_, index, _) {
                        final onVideo =
                            index >= 0 &&
                            index < total &&
                            widget.slides[index].isVideo;
                        if (!onVideo) return const SizedBox.shrink();
                        return _MuteButton(muted: _muted, onTap: _toggleMute);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).annotatedRegion(.light);
  }
}

class _MuteButton extends StatelessWidget {
  const _MuteButton({required this.muted, required this.onTap});

  final bool muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: muted ? 'Unmute' : 'Mute',
      child: DecoratedBox(
        decoration: const BoxDecoration(color: Colors.black45, shape: .circle),
        child: Padding(
          padding: const .all(10),
          child: Icon(
            muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),
      ).onTap(onTap),
    );
  }
}

class _SlideDots extends StatelessWidget {
  const _SlideDots({required this.index, required this.total});

  final int index;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${index + 1} of $total',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black45,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const .symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisSize: .min,
            children: [
              for (var i = 0; i < total; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const .symmetric(horizontal: 2),
                  width: i == index ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == index ? Colors.white : Colors.white54,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
