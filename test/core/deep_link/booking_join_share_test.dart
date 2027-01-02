import 'package:arana360/core/deep_link/deep_link_uri.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('join url uses the public site and share code', () {
    expect(
      bookingJoinUrl(shareCode: 'SHARE-1'),
      'https://sportivo.pk/join/SHARE-1',
    );
    expect(
      bookingJoinUrl(shareCode: 'SHARE-1', joinUrl: '/join/SHARE-1'),
      'https://sportivo.pk/join/SHARE-1',
    );
    expect(
      bookingJoinUrl(
        shareCode: 'SHARE-1',
        joinUrl: 'https://sportivo.pk/join/SHARE-1',
      ),
      'https://sportivo.pk/join/SHARE-1',
    );
  });

  test('share text includes the venue and join url', () {
    expect(
      bookingJoinShareText(shareCode: 'SHARE-1', venueName: 'Arena One'),
      'Join my game at Arena One:\nhttps://sportivo.pk/join/SHARE-1',
    );
    expect(
      bookingJoinShareText(shareCode: 'SHARE-1'),
      'Join my game:\nhttps://sportivo.pk/join/SHARE-1',
    );
  });
}
