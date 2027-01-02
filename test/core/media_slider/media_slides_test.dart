import 'package:arana360/core/media_slider/custom_image_carousel.dart';
import 'package:arana360/core/media_slider/media_url.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('slides put clips first and resolve stored paths once', () {
    final slides = buildMediaSlides(
      videoUrls: const [' https://cdn.example.com/clip.mp4 ', ''],
      urls: const ['/uploads/pitch.jpg', '  '],
    );
    expect(slides.map((slide) => slide.isVideo), [true, false]);
    expect(slides.first.url, 'https://cdn.example.com/clip.mp4');
    expect(slides.last.url, resolveMediaUrl('/uploads/pitch.jpg'));
  });

  test('decode size stays inside the cache cap', () {
    expect(mediaCachePx(400, 3), 1200);
    expect(mediaCachePx(500, 3), 1500);
    expect(mediaCachePx(700, 3), 1920);
    expect(mediaCachePx(900, 3, cap: 1600), 1600);
    expect(mediaCachePx(0, 3), 1);
  });
}
