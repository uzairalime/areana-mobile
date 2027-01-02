import 'package:arana360/core/consts/app_colors.dart';
import 'package:arana360/core/utils/player_date_format.dart';
import 'package:arana360/features/booking/model/areana_booking.dart';
import 'package:arana360/features/auth/model/auth_session.dart';
import 'package:arana360/features/bookings/model/user_booking.dart';
import 'package:arana360/features/games/model/game_post.dart';
import 'package:arana360/features/home/model/areana_models.dart';
import 'package:arana360/features/home/model/venue.dart';
import 'package:arana360/features/profile/model/profile_stats.dart';
import 'package:arana360/features/profile/model/user_review.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> bookingJson({
  String date = '2026-11-16',
  String status = 'confirmed',
}) => {
  'id': 'booking-1',
  'venueId': 'venue-1',
  'courtId': 'court-1',
  'date': date,
  'startMinutes': 1080,
  'endMinutes': 1200,
  'totalPrice': '6000.00',
  'discountAmount': '500.00',
  'status': status,
  'checkInCode': 'CHECK-1',
  'shareCode': 'SHARE-1',
  'venue': {
    'name': 'Football Arena',
    'address': 'DHA',
    'city': 'Lahore',
    'lat': '31.4657',
    'lng': '74.415',
    'images': ['https://example.com/arena.jpg'],
  },
  'court': {'name': 'Turf A', 'sport': 'Football'},
};

void main() {
  test(
    'refresh parses camelCase tokens and retains persisted session keys',
    () {
      final session = AuthSession.fromJson({
        'accessToken': 'new-access-token',
        'refreshToken': 'new-refresh-token',
        'user': {'id': 'player-1', 'name': 'Ali', 'email': 'ali@example.com'},
      });
      expect(session.accessToken, 'new-access-token');
      expect(session.refreshToken, 'new-refresh-token');
      expect(session.user.id, 'player-1');
      final stored = session.toJson();
      expect(stored['access_token'], 'new-access-token');
      expect(stored['refresh_token'], 'new-refresh-token');
      expect(AuthSession.fromJson(stored), session);
      expect(
        AuthSession.fromJson({'token': 'legacy-access'}).accessToken,
        'legacy-access',
      );
    },
  );

  test('discovery models accept numeric strings and preserve card fields', () {
    final venue = AreanaVenue.fromJson({
      'id': 'venue-1',
      'name': 'Football Arena',
      'address': 'DHA',
      'city': 'Lahore',
      'sports': ['Football'],
      'fromPrice': '3000.75',
      'rating': '4.8',
      'ratingCount': '15',
      'lat': '31.4657',
      'lng': '74.415',
      '_count': {'courts': '2'},
    });
    final card = venue.toVenue();
    expect(card.priceFrom, 3000);
    expect(card.hasOffer, isFalse);
    expect(card.rating, 4.8);
    expect(card.reviewCount, 15);
    expect(card.hasCoordinates, isTrue);
    expect(card.courtsLabel, '2 courts');
    expect(card.location, 'DHA, Lahore');
    expect(card.hasCover, isFalse);

    final offered = AreanaVenue.fromJson({
      'id': 'venue-offer',
      'name': 'Sports Arena360 Haroonabad',
      'address': 'Main Head 7R road',
      'city': 'Haroonabad',
      'fromPrice': 1005,
      'originalFromPrice': 1500,
      'cardOffer': {
        'kind': 'percent',
        'scope': 'normal',
        'value': 33,
        'label': '33% off',
      },
    }).toVenue();
    expect(offered.priceFrom, 1005);
    expect(offered.originalPriceFrom, 1500);
    expect(offered.offerBadge, '33% off');
    expect(offered.hasOffer, isTrue);
    expect(offered.hasDiscountedPrice, isTrue);

    final withPhotos = AreanaVenue.fromJson({
      'id': 'venue-2',
      'name': 'Padel Club',
      'address': 'Gulberg',
      'city': 'Lahore',
      'images': [
        'https://cdn.example.com/a.jpg',
        {'url': 'https://cdn.example.com/b.jpg'},
      ],
      'videos': ['https://cdn.example.com/clip.mp4'],
    }).toVenue();
    expect(withPhotos.coverUrl, 'https://cdn.example.com/a.jpg');
    expect(withPhotos.imageUrls, [
      'https://cdn.example.com/a.jpg',
      'https://cdn.example.com/b.jpg',
    ]);
    expect(withPhotos.videoUrl, 'https://cdn.example.com/clip.mp4');
    expect(withPhotos.hasCover, isTrue);

    final photoObjects = AreanaVenue.fromJson({
      'id': 'venue-3',
      'name': 'Arena',
      'address': 'Main',
      'city': 'Haroonabad',
      'photos': [
        {'url': '/uploads/pitch.jpg'},
        {'url': '/uploads/stand.jpg'},
      ],
    });
    expect(photoObjects.images, ['/uploads/pitch.jpg', '/uploads/stand.jpg']);

    final courtPhotos = AreanaCourt.fromJson({
      'id': 'court-photo',
      'sport': 'Football',
      'photos': [
        {'url': '/uploads/football.jpg', 'blurhash': 'abc'},
      ],
    });
    expect(courtPhotos.images, ['/uploads/football.jpg']);
    expect(AreanaVenue.fromJson(venue.toJson()), venue);

    final court = AreanaCourt.fromJson({
      'id': 'court-1',
      'pricePerHour': '3000.75',
      'slotMinutes': '60',
    });
    expect(court.pricePerHour, 3000);
    expect(court.slotMinutes, 60);
  });

  test('venue detail keeps complete FAQs and drops empty ones', () {
    final detail = AreanaVenueDetail.fromJson({
      'id': 'venue-1',
      'name': 'Sports Arena360 Haroonabad',
      'address': 'Haroonabad',
      'city': 'Haroonabad',
      'faqs': [
        {
          'q': 'How old Sports Arena360 Haroonabad?',
          'a': 'Sports Arena360 Haroonabad was built in 2026.',
        },
        {'q': '  ', 'a': 'Missing question'},
        {'q': 'Hours?', 'a': ''},
        {'question': 'Parking?', 'answer': 'Yes, on site.'},
      ],
    });
    expect(detail.faqs, hasLength(2));
    expect(detail.faqs.first.question, 'How old Sports Arena360 Haroonabad?');
    expect(
      detail.faqs.first.answer,
      'Sports Arena360 Haroonabad was built in 2026.',
    );
    expect(detail.faqs.last.question, 'Parking?');
    expect(AreanaVenueDetail.fromJson({'id': 'venue-2'}).faqs, isEmpty);
  });

  test('venue detail keeps every live offer from the same arena', () {
    final detail = AreanaVenueDetail.fromJson({
      'id': 'venue-1',
      'name': 'Sports Arena360 Haroonabad',
      'address': 'Haroonabad',
      'city': 'Haroonabad',
      'liveOffer': {
        'id': 'offer-old',
        'venueId': 'venue-1',
        'title': '14 August offer',
        'label': '30% off',
        'kind': 'percent',
        'normalValue': 30,
        'peakValue': 10,
      },
      'liveOffers': [
        {
          'id': 'offer-new',
          'venueId': 'venue-1',
          'title': 'Weekend cut',
          'label': '15% off',
          'kind': 'percent',
          'normalValue': 15,
          'peakValue': 5,
        },
        {
          'id': 'offer-old',
          'venueId': 'venue-1',
          'title': '14 August offer',
          'label': '30% off',
          'kind': 'percent',
          'normalValue': 30,
          'peakValue': 10,
        },
      ],
    });
    expect(detail.visibleOffers, hasLength(2));
    expect(detail.visibleOffers.map((offer) => offer.id), [
      'offer-new',
      'offer-old',
    ]);
    expect(detail.liveOffer?.id, 'offer-old');
  });

  test(
    'venue detail falls back to the headline offer when the list is absent',
    () {
      final detail = AreanaVenueDetail.fromJson({
        'id': 'venue-1',
        'name': 'Sports Arena360 Haroonabad',
        'liveOffer': {
          'id': 'offer-old',
          'venueId': 'venue-1',
          'title': '14 August offer',
          'label': '30% off',
        },
      });
      expect(detail.visibleOffers, hasLength(1));
      expect(detail.visibleOffers.single.id, 'offer-old');
    },
  );

  test('booking, promo and availability retain Decimal price parsing', () {
    final booking = BookingConfirmation.fromJson(bookingJson());
    expect(booking.amountDue, 6000);
    expect(booking.discountAmount, 500);
    expect(booking.slotCount, 2);
    expect(booking.timeLabel, '18:00 – 20:00');
    expect(booking.venueName, 'Football Arena');
    expect(booking.dateLabel, PlayerDateFormat.card(DateTime(2026, 11, 16)));
    expect(
      BookingConfirmation.fromJson(
        bookingJson(date: '2026-11-19T00:00:00.000Z'),
      ).dateLabel,
      PlayerDateFormat.card(DateTime(2026, 11, 19)),
    );

    final promo = PromoPreview.fromJson({
      'promo': {'code': 'PLAY', 'kind': 'flat', 'value': '500.00'},
      'discount': '500.00',
    });
    expect(promo.discount, 500);
    expect(promo.value, 500);
    expect(promo.maxDiscount, isNull);

    final slot = AvailabilitySlot.fromJson({
      'startMinutes': '1080',
      'endMinutes': '1140',
      'price': '3000.00',
      'available': true,
    });
    expect(slot.price, 3000);
    expect(slot.label, '18:00 – 19:00');
    expect(slot.startClockLabel, '6:00 PM');
    expect(slot.available, isTrue);

    final overnight = AvailabilitySlot.fromJson({
      'startMinutes': 1500,
      'endMinutes': 1560,
      'price': 1620,
      'available': true,
    });
    expect(overnight.label, '01:00 – 02:00 (+1 day)');
    expect(overnight.startClockLabel, '1:00 AM +1');
    expect(
      BookingConfirmation.fromJson(
        bookingJson()
          ..['startMinutes'] = 1380
          ..['endMinutes'] = 1500,
      ).timeLabel,
      '23:00 – 01:00 (+1 day)',
    );
  });

  test('player booking handles Prisma DATE without falling back to now', () {
    final expected = DateTime(2026, 11, 16, 18);
    for (final date in [
      '2026-11-16',
      '2026-11-16T00:00:00.000Z',
      '2026-11-16T00:00:00+05:00',
    ]) {
      final booking = UserBooking.fromJson(bookingJson(date: date));
      expect(booking.occurredAt, expected);
      expect(booking.amountDue, 6000);
      expect(booking.venueLat, 31.4657);
      expect(booking.venueLng, 74.415);
      expect(booking.timeLabel, '18:00 – 20:00');
      expect(booking.startMinutes, 1080);
      expect(booking.durationMinutes, 120);
      expect(booking.canModify, isTrue);
      expect(booking.scheduleLine, isNot(contains('T00:00')));
      expect(booking.displayDate.contains('Nov'), isTrue);
    }

    final overnight = UserBooking.fromJson(
      bookingJson()
        ..['startMinutes'] = 1500
        ..['endMinutes'] = 1560,
    );
    expect(overnight.startMinutes, 1500);
    expect(overnight.durationMinutes, 60);
    expect(overnight.timeLabel, '01:00 – 02:00 (+1 day)');
  });

  test('pending bookings can still be moved before the arena confirms', () {
    final booking = UserBooking.fromJson(bookingJson(status: 'pending'));
    expect(booking.status, UserBookingStatus.pending);
    expect(booking.isUpcoming, isTrue);
    expect(booking.canModify, isTrue);
  });

  test('no-show bookings stay in past and cannot expose upcoming actions', () {
    final booking = UserBooking.fromJson(bookingJson(status: 'no_show'));
    expect(booking.status, UserBookingStatus.noShow);
    expect(booking.status.label, 'No show');
    expect(booking.status.apiValue, 'no_show');
    expect(booking.isPast, isTrue);
    expect(booking.isUpcoming, isFalse);
    expect(booking.canModify, isFalse);
    expect(booking.canAddReview, isFalse);
  });

  test(
    'player booking from confirmation keeps venue photo and upcoming status',
    () {
      final confirmation = BookingConfirmation.fromJson(bookingJson());
      final venue = Venue(
        id: 'venue-1',
        name: 'Football Arena',
        sport: 'Football',
        location: 'DHA, Lahore',
        priceFrom: 2500,
        amenities: const [],
        nextSlot: '',
        heroColor: AppColors.primary,
        imageUrls: const ['https://example.com/arena.jpg'],
      );
      final booking = UserBooking.fromConfirmation(confirmation, venue: venue);
      expect(booking.id, 'booking-1');
      expect(booking.venueName, 'Football Arena');
      expect(booking.imageUrl, 'https://example.com/arena.jpg');
      expect(booking.isUpcoming, isTrue);
      expect(booking.timeLabel, '18:00 – 20:00');
    },
  );

  test('game prices and counts accept the same numeric payload variants', () {
    final game = GamePost.fromJson({
      'id': 'game-1',
      'startMinutes': '1080',
      'playersNeeded': '5',
      'pricePerPlayer': '600.50',
      'courtFee': '3000.00',
      'distanceKm': '2.5',
      '_count': {'participants': '4'},
    });
    expect(game.startMinutes, 1080);
    expect(game.playersNeeded, 5);
    expect(game.participantCount, 4);
    expect(game.pricePerPlayer, 600.5);
    expect(game.courtFee, 3000);
    expect(game.distanceKm, 2.5);
  });

  test('persisted venue and profile data accept Decimal strings safely', () {
    final venue = Venue.fromJson({
      'id': 'venue-1',
      'price_from': '3000.00',
      'rating': '4.8',
      'review_count': '15',
      'latitude': '31.4657',
      'longitude': '74.415',
    });
    expect(venue.priceFrom, 3000);
    expect(venue.rating, 4.8);
    expect(venue.hasCoordinates, isTrue);
    expect(Venue.fromJson(venue.toJson()), venue);
    expect(ProfileStats.fromJson({'hours_played': '12.0'}).hoursPlayed, 12);
    expect(UserReview.fromJson({'rating': '5'}).displayRating, 5);
  });

  test('player dates show today/tomorrow and a short weekday label', () {
    final today = DateTime(2026, 11, 20);
    expect(
      PlayerDateFormat.card(DateTime(2026, 11, 20, 18), now: today),
      'Today',
    );
    expect(
      PlayerDateFormat.card(DateTime(2026, 11, 21, 10), now: today),
      'Tomorrow',
    );
    expect(
      PlayerDateFormat.card(DateTime(2026, 11, 16, 18), now: today),
      'Mon, 16 Nov',
    );
  });
}
