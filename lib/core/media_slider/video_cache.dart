import 'dart:async';
import 'dart:io';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:video_player/video_player.dart';

import 'media_url.dart';

const _playableExtensions = {'mp4', 'mov', 'm4v', 'webm'};

/// HLS stays on the network. A cached playlist file cannot play by itself.
bool isHlsVideo(String url) {
  final path = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
  return path.endsWith('.m3u8');
}

/// iOS AVPlayer needs a real media extension on cached files.
String videoCacheExtension(String url) {
  final path = Uri.tryParse(url)?.path ?? url;
  final dot = path.lastIndexOf('.');
  if (dot < 0 || dot == path.length - 1) return 'mp4';
  final ext = path.substring(dot + 1).toLowerCase();
  if (_playableExtensions.contains(ext)) return ext;
  return 'mp4';
}

/// Disk cache for venue clips. Separate from the photo cache so a few
/// videos cannot evict the image store.
class VideoCache {
  VideoCache._();

  static final CacheManager manager = CacheManager(
    Config(
      'sportivoVenueVideos',
      stalePeriod: const Duration(days: 14),
      maxNrOfCacheObjects: 24,
    ),
  );

  static final _inflight = <String, Future<void>>{};

  /// Downloads [url] once. Safe to call from cards and the detail carousel.
  static Future<void> prefetch(String url) {
    final resolved = resolveMediaUrl(url);
    if (resolved.isEmpty || isHlsVideo(resolved)) return Future<void>.value();
    return _inflight.putIfAbsent(resolved, () async {
      try {
        final cached = await manager.getFileFromCache(resolved);
        if (cached != null && await cached.file.exists()) return;
        await manager.downloadFile(resolved);
      } catch (_) {
        // Playback still streams. The next open can try the cache again.
      } finally {
        _inflight.remove(resolved);
      }
    });
  }

  static Future<File?> cachedPlayableFile(String url) async {
    final resolved = resolveMediaUrl(url);
    if (resolved.isEmpty || isHlsVideo(resolved)) return null;
    try {
      final cached = await manager.getFileFromCache(resolved);
      if (cached == null || !await cached.file.exists()) return null;
      return await playableFile(cached.file.path, resolved);
    } catch (_) {
      return null;
    }
  }

  /// Copies a cache hit onto a path with a media extension when needed.
  static Future<File> playableFile(String cachedPath, String url) async {
    final ext = videoCacheExtension(url);
    if (cachedPath.toLowerCase().endsWith('.$ext')) {
      return File(cachedPath);
    }
    final target = File('$cachedPath.$ext');
    if (!await target.exists()) {
      await File(cachedPath).copy(target.path);
    }
    return target;
  }

  static VideoPlayerController networkController(String url) {
    return VideoPlayerController.networkUrl(Uri.parse(resolveMediaUrl(url)));
  }

  /// Cached file when present, otherwise a network stream.
  static Future<VideoPlayerController> controllerFor(String url) async {
    final file = await cachedPlayableFile(url);
    if (file != null) return VideoPlayerController.file(file);
    return networkController(url);
  }
}
