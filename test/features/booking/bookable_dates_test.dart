import 'package:arana360/features/booking/cubit/booking_state.dart';
import 'package:arana360/features/booking/widgets/bookable_date_picker.dart';
import 'package:arana360/features/home/model/court_filter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('booking window follows the venue limit and stays capped', () {
    final today = DateTime(2026, 12, 21);
    expect(bookableDates(7, from: today).map(formatDate), [
      '2026-12-21',
      '2026-12-22',
      '2026-12-23',
      '2026-12-24',
      '2026-12-25',
      '2026-12-26',
      '2026-12-27',
      '2026-12-28',
    ]);
    expect(bookableDates(90, from: today), hasLength(31));
    expect(bookableDates(0, from: today), hasLength(2));
    expect(bookingWindowDays(null), 14);
    expect(
      bookableDates(7, from: today, includeYesterday: true).first,
      DateTime(2026, 12, 20),
    );
  });

  testWidgets('custom date picker opens on the next open days', (tester) async {
    final days = bookableDates(14, from: DateTime(2026, 12, 21));
    await tester.pumpWidget(
      MaterialApp(
        home: BookableDateDialog(
          days: days,
          initialDate: DateTime(2026, 12, 21),
        ),
      ),
    );
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Open through 4 Jan'), findsOneWidget);
    expect(find.widgetWithText(InkWell, '22'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pump();
    expect(find.text('January 2027'), findsOneWidget);
    expect(find.widgetWithText(InkWell, '4'), findsOneWidget);
    expect(find.widgetWithText(InkWell, '5'), findsNothing);
    expect(find.text('5'), findsOneWidget);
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
