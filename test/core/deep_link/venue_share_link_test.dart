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
      'https://api.arenax.buzz/venues/venue-20',
    );
  });

  test('https venue link opens the venue in the app', () {
    final intent = resolveDeepLinkIntent(
      Uri.parse('https://api.arenax.buzz/venues/venue-20'),
    );
    expect(intent, isA<VenueIntent>());
    expect((intent as VenueIntent).venueId, 'venue-20');
    expect(intent.requiresAuth, isFalse);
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

  test('custom scheme venue link opens the same venue', () {
    final intent = resolveDeepLinkIntent(
      Uri.parse('pitchside://venues/venue-20'),
    );
    expect(intent, isA<VenueIntent>());
    expect((intent as VenueIntent).venueId, 'venue-20');
  });
}
