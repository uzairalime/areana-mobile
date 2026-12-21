import 'package:arana360/features/booking/cubit/booking_state.dart';
import 'package:arana360/features/home/model/court_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('booking window follows the venue limit and stays capped', () {
    final today = DateTime(2026, 12, 21);
    expect(
      bookableDates(7, from: today).map(formatDate),
      [
        '2026-12-21',
        '2026-12-22',
        '2026-12-23',
        '2026-12-24',
        '2026-12-25',
        '2026-12-26',
        '2026-12-27',
      ],
    );
    expect(bookableDates(90, from: today), hasLength(30));
    expect(bookableDates(0, from: today), hasLength(1));
    expect(bookingWindowDays(null), 14);
  });

  test('known amenities keep one icon', () {
    expect(
      CourtFilterPresets.iconForAmenity(' parking '),
      CourtFilterPresets.amenityOptions.first.icon,
    );
    expect(
      CourtFilterPresets.iconForAmenity('Floodlights'),
      isNot(CourtFilterPresets.iconForAmenity('Something else')),
    );
  });
}
