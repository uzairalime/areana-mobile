import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../consts/app_icons.dart';
import '../extensions/extensions.dart';
import '../utils/app_haptics.dart';
import 'cache_image.dart';
import 'muted_loop_video.dart';
import 'video_cache.dart';

class MediaSlide {
  const MediaSlide({required this.url, required this.isVideo});

  final String url;
  final bool isVideo;
}

/// Videos first, then photos. Empty and blank URLs are dropped.
/// Paths are resolved once so the image cache and the player share one key.
List<MediaSlide> buildMediaSlides({
  required List<String> urls,
  List<String> videoUrls = const [],
}) {
  final slides = <MediaSlide>[];
  for (final url in videoUrls) {
    final resolved = resolveMediaUrl(url);
    if (resolved.isEmpty) continue;
    slides.add(MediaSlide(url: resolved, isVideo: true));
  }
  for (final url in urls) {
    final resolved = resolveMediaUrl(url);
    if (resolved.isEmpty) continue;
    slides.add(MediaSlide(url: resolved, isVideo: false));
  }
  return slides;
}

/// One hero height for venue detail, booking, and the slot picker.
double venueCarouselHeight(BuildContext context) {
  return MediaQuery.sizeOf(context).height * 0.5;
}

/// Decoded bitmap size for a logical box. Capped so a 3x phone does not
/// keep a full-resolution photo in the image cache.
int mediaCachePx(double logical, double devicePixelRatio, {int cap = 1920}) {
  final px = (logical * devicePixelRatio).round();
  if (px < 1) return 1;
  if (px > cap) return cap;
  return px;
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
  final _page = PageController();
  final _index = ValueNotifier<int>(0);
  final _muted = ValueNotifier<bool>(true);

  /// False while the fullscreen viewer is open, so the inline clip is released.
  final _playing = ValueNotifier<bool>(true);
  late final Listenable _slideListen = Listenable.merge([
    _index,
    _muted,
    _playing,
  ]);
  late final Listenable _chromeListen = Listenable.merge([_index, _muted]);

  List<MediaSlide> _slides = const [];
  var _cacheWidth = 1080;

  int get _total {
    if (_slides.isNotEmpty) return _slides.length;
    return widget.fallback == null ? 0 : 1;
  }

  String get _posterUrl {
    for (final slide in _slides) {
      if (!slide.isVideo) return slide.url;
    }
    return '';
  }

  @override
  void initState() {
    super.initState();
    _slides = buildMediaSlides(urls: widget.urls, videoUrls: widget.videoUrls);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _preloadAfter(_index.value);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final width = MediaQuery.sizeOf(context).width;
    _cacheWidth = mediaCachePx(width, dpr);
  }

  @override
  void didUpdateWidget(CustomImageCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (listEquals(oldWidget.urls, widget.urls) &&
        listEquals(oldWidget.videoUrls, widget.videoUrls)) {
      return;
    }
    _slides = buildMediaSlides(urls: widget.urls, videoUrls: widget.videoUrls);
    final last = _slides.isEmpty ? 0 : _slides.length - 1;
    if (_index.value > last) {
      _index.value = 0;
      if (_page.hasClients) _page.jumpToPage(0);
    }
    _preloadAfter(_index.value);
  }

  @override
  void dispose() {
    _page.dispose();
    _index.dispose();
    _muted.dispose();
    _playing.dispose();
    super.dispose();
  }

  /// Next photo at the paint size, plus any later clip so a swipe can
  /// start from disk instead of a blank player.
  void _preloadAfter(int index) {
    if (!mounted) return;
    var photoQueued = false;
    var videoQueued = false;
    for (var i = index + 1; i < _slides.length; i++) {
      final slide = _slides[i];
      if (slide.isVideo) {
        if (videoQueued) continue;
        videoQueued = true;
        unawaited(VideoCache.prefetch(slide.url));
        continue;
      }
      if (photoQueued) continue;
      photoQueued = true;
      precacheImage(
        ResizeImage.resizeIfNeeded(
          _cacheWidth,
          null,
          CachedNetworkImageProvider(slide.url),
        ),
        context,
        onError: (_, _) {},
      );
    }
  }

  Future<void> _openFullscreen(int index) async {
    if (_slides.isEmpty) return;
    AppHaptics.selection();
    _playing.value = false;
    try {
      final muted = await Navigator.of(context).push<bool>(
        PageRouteBuilder<bool>(
          opaque: false,
          barrierDismissible: true,
          pageBuilder: (_, _, _) => MediaSlideView(
            slides: _slides,
            initialIndex: index,
            initialMuted: _muted.value,
            heroTagPrefix: widget.heroTagPrefix,
            fallback: widget.fallback,
          ),
          transitionsBuilder: (_, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
      if (!mounted || muted == null) return;
      _muted.value = muted;
    } finally {
      if (mounted) _playing.value = true;
    }
  }

  void _toggleMute() {
    AppHaptics.selection();
    _muted.value = !_muted.value;
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.radius;
    final total = _total;
    if (total == 0) return SizedBox(height: widget.height);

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
              controller: _page,
              itemCount: _slides.length,
              allowImplicitScrolling: false,
              onPageChanged: (index) {
                _index.value = index;
                _preloadAfter(index);
              },
              itemBuilder: (context, index) {
                return _CarouselPage(
                  key: ValueKey('$index-${_slides[index].url}'),
                  slide: _slides[index],
                  index: index,
                  listen: _slideListen,
                  page: _index,
                  muted: _muted,
                  playing: _playing,
                  cacheWidth: _cacheWidth,
                  height: widget.height,
                  posterUrl: _posterUrl,
                  fallback: widget.fallback,
                  heroTag: '${widget.heroTagPrefix}-$index',
                  onTap: () => _openFullscreen(index),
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
                            AppIcons.back,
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
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: ListenableBuilder(
              listenable: _chromeListen,
              child: widget.bottomLeft,
              builder: (context, address) {
                final currentIndex = _index.value;
                final onVideo =
                    currentIndex >= 0 &&
                    currentIndex < _slides.length &&
                    _slides[currentIndex].isVideo;
                final showPager = onVideo || total > 1;
                final pager = Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .end,
                  children: [
                    if (onVideo) ...[
                      _MuteButton(muted: _muted.value, onTap: _toggleMute),
                      if (total > 1) 8.h,
                    ],
                    if (total > 1)
                      _SlideDots(index: currentIndex, total: total),
                  ],
                );
                if (address == null) {
                  return Align(alignment: Alignment.centerRight, child: pager);
                }
                return Row(
                  crossAxisAlignment: .end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: address,
                      ),
                    ),
                    if (showPager) ...[16.w, pager],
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
  late final ValueNotifier<bool> _muted;
  late final Listenable _listen;
  var _cacheWidth = 1600;
  static const _fallback = ColoredBox(color: Colors.black);

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialIndex);
    _currentIndex = ValueNotifier(widget.initialIndex);
    _muted = ValueNotifier(widget.initialMuted);
    _listen = Listenable.merge([_currentIndex, _muted]);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final edge = size.width > size.height ? size.width : size.height;
    _cacheWidth = mediaCachePx(edge, dpr, cap: 1600);
  }

  void _close() => Navigator.of(context).pop(_muted.value);

  void _toggleMute() {
    AppHaptics.selection();
    _muted.value = !_muted.value;
  }

  @override
  void dispose() {
    _pageController.dispose();
    _currentIndex.dispose();
    _muted.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.slides.length;
    final fallback = widget.fallback ?? _fallback;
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
              allowImplicitScrolling: false,
              onPageChanged: (i) => _currentIndex.value = i,
              itemBuilder: (context, index) {
                final slide = widget.slides[index];
                if (slide.isVideo) {
                  return ListenableBuilder(
                    listenable: _listen,
                    child: fallback,
                    builder: (context, poster) {
                      return ActiveSlideVideo(
                        url: slide.url,
                        active: _currentIndex.value == index,
                        muted: _muted.value,
                        placeholder: const VideoLoadShimmer(),
                        fallback: poster ?? _fallback,
                      );
                    },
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
                      memCacheWidth: _cacheWidth,
                      errorWidget: fallback,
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
                      child: Icon(AppIcons.back, color: Colors.white, size: 20),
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
                    child: ListenableBuilder(
                      listenable: _listen,
                      builder: (_, _) {
                        final index = _currentIndex.value;
                        final onVideo =
                            index >= 0 &&
                            index < total &&
                            widget.slides[index].isVideo;
                        if (!onVideo) return const SizedBox.shrink();
                        return _MuteButton(
                          muted: _muted.value,
                          onTap: _toggleMute,
                        );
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

class _CarouselPage extends StatelessWidget {
  const _CarouselPage({
    super.key,
    required this.slide,
    required this.index,
    required this.listen,
    required this.page,
    required this.muted,
    required this.playing,
    required this.cacheWidth,
    required this.height,
    required this.posterUrl,
    required this.heroTag,
    required this.onTap,
    this.fallback,
  });

  final MediaSlide slide;
  final int index;
  final Listenable listen;
  final ValueNotifier<int> page;
  final ValueNotifier<bool> muted;
  final ValueNotifier<bool> playing;
  final int cacheWidth;
  final double height;
  final String posterUrl;
  final String heroTag;
  final VoidCallback onTap;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    if (slide.isVideo) {
      return ListenableBuilder(
        listenable: listen,
        child: CacheImage(
          url: posterUrl,
          height: height,
          width: double.infinity,
          memCacheWidth: cacheWidth,
          errorWidget: fallback,
        ),
        builder: (context, poster) {
          return RepaintBoundary(
            child: ActiveSlideVideo(
              url: slide.url,
              active: page.value == index && playing.value,
              muted: muted.value,
              placeholder: const VideoLoadShimmer(),
              fallback: poster ?? const SizedBox.shrink(),
            ).onTap(onTap),
          );
        },
      );
    }
    return Hero(
      tag: heroTag,
      child: Material(
        type: .transparency,
        child: RepaintBoundary(
          child: CacheImage(
            url: slide.url,
            height: height,
            width: double.infinity,
            memCacheWidth: cacheWidth,
            errorWidget: fallback,
          ).onTap(onTap),
        ),
      ),
    );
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
