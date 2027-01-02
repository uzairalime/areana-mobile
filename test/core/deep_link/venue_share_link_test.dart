import 'package:arana360/core/config/app_config.dart';
import 'package:arana360/core/deep_link/deep_link_resolver.dart';
import 'package:arana360/core/deep_link/deep_link_intent.dart';
import 'package:arana360/core/deep_link/deep_link_uri.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('share text includes the title, place, and venue url', () {
    final text = venueShareText(
      name: 'Squash Court 20',
      location: '31 Sports Lane, Lahore',
      venueId: 'venue-20',
    );
    expect(
      text,
      'Check out this amazing venue:\n'
      'Squash Court 20\n'
      '31 Sports Lane, Lahore\n'
      'https://sportivo.pk/venues/venue-20',
    );
  });

  test('share url is the public venue page', () {
    expect(
      venueShareUrl('cmxuootbb000gqnf1w2gjhf0t'),
      'https://sportivo.pk/venues/cmxuootbb000gqnf1w2gjhf0t',
    );
    expect(venueShareUrl(' venue-20 '), 'https://sportivo.pk/venues/venue-20');
    expect(
      venueShareUrl('sports-arena360-haroonabad'),
      'https://sportivo.pk/venues/sports-arena360-haroonabad',
    );
  });

  test('staging and Sportivo Dev share the staging website', () {
    expect(
      AppConfig.publicWebOriginFor(flavor: 'development'),
      'https://stagging.sportivo.pk',
    );
    expect(
      AppConfig.publicWebOriginFor(
        flavor: 'production',
        applicationId: 'com.zorixsolutions.arana.dev',
      ),
      'https://stagging.sportivo.pk',
    );
    expect(
      AppConfig.publicWebOriginFor(
        flavor: 'production',
        applicationId: 'com.zorixsolutions.arana',
      ),
      'https://sportivo.pk',
    );
    expect(
      '${AppConfig.stagingWebOrigin}/venues/sports-arena360-haroonabad',
      'https://stagging.sportivo.pk/venues/sports-arena360-haroonabad',
    );
  });

  test('slug venue link opens the venue in the app', () {
    final intent = resolveDeepLinkIntent(
      Uri.parse('https://sportivo.pk/venues/sports-arena360-haroonabad'),
    );
    expect(intent, isA<VenueIntent>());
    expect((intent as VenueIntent).venueId, 'sports-arena360-haroonabad');
  });

  test('https venue link opens the venue in the app', () {
    for (final url in [
      'https://sportivo.pk/venues/venue-20',
      'https://www.sportivo.pk/venues/venue-20',
      'https://stagging.sportivo.pk/venues/venue-20',
      'https://api.arenax.buzz/venues/venue-20',
    ]) {
      final intent = resolveDeepLinkIntent(Uri.parse(url));
      expect(intent, isA<VenueIntent>(), reason: url);
      expect((intent as VenueIntent).venueId, 'venue-20');
      expect(intent.requiresAuth, isFalse);
    }
  });

  test('unknown host is not treated as an app link', () {
    final intent = resolveDeepLinkIntent(
      Uri.parse('https://example.com/venues/venue-20'),
    );
    expect(intent, isA<UnsupportedDeepLinkIntent>());
  });

  test('booking inbox link opens that booking', () {
    final intent = resolveDeepLinkIntent(
      Uri.parse('https://api.arenax.buzz/bookings/booking-1'),
    );
    expect(intent, isA<BookingDetailIntent>());
    expect((intent as BookingDetailIntent).bookingId, 'booking-1');
  });

  test('bookings tab link still opens the list', () {
    final intent = resolveDeepLinkIntent(
      Uri.parse('https://api.arenax.buzz/bookings?tab=past'),
    );
    expect(intent, isA<BookingsIntent>());
    expect((intent as BookingsIntent).tab, 'past');
  });

  test('join link opens the bookings tab', () {
    final intent = resolveDeepLinkIntent(
      Uri.parse('https://stagging.sportivo.pk/join/squad-1'),
    );
    expect(intent, isA<JoinIntent>());
    expect((intent as JoinIntent).shareCode, 'squad-1');
  });

  test('custom scheme venue link opens the same venue', () {
    final intent = resolveDeepLinkIntent(
      Uri.parse('pitchside://venues/venue-20'),
    );
    expect(intent, isA<VenueIntent>());
    expect((intent as VenueIntent).venueId, 'venue-20');
  });
}
