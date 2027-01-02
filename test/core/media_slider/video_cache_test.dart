import 'dart:io';

import 'package:arana360/core/media_slider/muted_loop_video.dart';
import 'package:arana360/core/media_slider/video_cache.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('clip cache keeps a playable extension and skips HLS files', () {
    expect(videoCacheExtension('https://cdn.example.com/clip.mp4'), 'mp4');
    expect(videoCacheExtension('https://cdn.example.com/clip.MOV'), 'mov');
    expect(videoCacheExtension('https://cdn.example.com/clip'), 'mp4');
    expect(isHlsVideo('https://cdn.example.com/live.m3u8'), isTrue);
    expect(isHlsVideo('https://cdn.example.com/clip.mp4'), isFalse);
  });

  test(
    'cached clip without an extension is copied to a playable path',
    () async {
      final dir = await Directory.systemTemp.createTemp('sportivo-video-cache');
      addTearDown(() => dir.delete(recursive: true));
      final cached = File('${dir.path}/clip-bytes');
      await cached.writeAsBytes(const [0, 1, 2, 3]);

      final playable = await VideoCache.playableFile(
        cached.path,
        'https://cdn.example.com/pitch.mp4',
      );

      expect(playable.path, '${cached.path}.mp4');
      expect(await playable.readAsBytes(), [0, 1, 2, 3]);
      expect(await cached.exists(), isTrue);
    },
  );

  testWidgets('inactive clip keeps the poster and never paints a player', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 200,
          height: 200,
          child: ActiveSlideVideo(
            url: 'https://cdn.example.com/clip.mp4',
            active: false,
            fallback: ColoredBox(
              color: Color(0xFF0D1B14),
              child: Text('poster'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('poster'), findsOneWidget);
    expect(find.byType(ActiveSlideVideo), findsOneWidget);
  });

  testWidgets('opening clip shows the shimmer placeholder', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SizedBox(
          width: 200,
          height: 200,
          child: ActiveSlideVideo(
            url: 'https://cdn.example.com/clip.mp4',
            active: true,
            placeholder: Text('loading-clip'),
            fallback: Text('poster'),
          ),
        ),
      ),
    );

    expect(find.text('loading-clip'), findsOneWidget);
    expect(find.text('poster'), findsNothing);
  });
}
