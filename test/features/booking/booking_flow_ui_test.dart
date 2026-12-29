import 'package:arana360/core/consts/app_colors.dart';
import 'package:arana360/features/booking/model/booking_contact.dart';
import 'package:arana360/features/booking/model/booking_profile_gate.dart';
import 'package:arana360/features/bookings/model/cancel_reasons.dart';
import 'package:arana360/features/bookings/model/user_booking.dart';
import 'package:arana360/features/bookings/widgets/booking_cancel_dialog.dart';
import 'package:arana360/features/home/model/areana_models.dart';
import 'package:arana360/features/home/widgets/venue_court_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

AreanaCourt _court({bool indoor = false}) => AreanaCourt(
  id: 'court-1',
  venueId: 'venue-1',
  name: 'Court A',
  sport: 'Cricket',
  indoor: indoor,
  pricePerHour: 2500,
);

UserBooking _booking() => UserBooking(
  id: 'booking-1',
  code: 'AB12CD',
  venueId: 'venue-1',
  venueName: 'Arena One',
  sport: 'Cricket',
  location: 'Lahore',
  dateLabel: '2026-12-28',
  timeLabel: '18:00 – 19:00',
  courtLabel: 'Court A',
  durationLabel: '60 min',
  amountDue: 2500,
  status: UserBookingStatus.confirmed,
  heroColor: AppColors.primary,
  occurredAt: DateTime(2026, 12, 28, 18),
);

void main() {
  test('your info needs name and mobile, never email', () {
    expect(bookingContactIssue('', '03001234567'), isNotNull);
    expect(bookingContactIssue('Ali', '123'), isNotNull);
    expect(bookingContactIssue('Ali Khan', '+92 300 1234567'), isNull);
  });

  test('Google players missing a phone can stay on booking screens', () {
    expect(isBookingNext('checkout'), isTrue);
    expect(isBookingFlowPath('/booking/checkout'), isTrue);
    expect(isBookingFlowPath('/booking/slot'), isTrue);
    expect(isBookingFlowPath('/venue/abc'), isTrue);
    expect(isBookingFlowPath('/home'), isFalse);
    expect(isBookingNext('/auth'), isFalse);
  });

  test('cancel needs a shown option, and Other needs typed text', () {
    expect(cancelReasonIssue('', ''), isNotNull);
    expect(cancelReasonIssue('Other', 'no'), isNotNull);
    expect(resolvedCancelReason('Weather', ''), 'Weather');
    expect(resolvedCancelReason('Other', '  Rain delay  '), 'Rain delay');
  });

  testWidgets(
    'detail court card shows sport and indoor, and is not selectable',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VenueCourtCard.detail(court: _court(indoor: true)),
          ),
        ),
      );
      expect(find.text('Court A'), findsNothing);
      expect(find.text('Rs 2,500/hr'), findsNothing);
      expect(find.text('Cricket · Indoor'), findsOneWidget);
      expect(find.text('Cricket'), findsNothing);
      expect(find.text('Indoor'), findsNothing);
      expect(find.byIcon(Icons.sports_cricket), findsOneWidget);
      expect(find.byIcon(Icons.house_outlined), findsNothing);
      await tester.tap(find.text('Cricket · Indoor'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('booking court card still shows name and price', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VenueCourtCard(
            court: _court(indoor: true),
            coverUrl: '',
            heroColor: AppColors.primary,
          ),
        ),
      ),
    );
    expect(find.text('Court A'), findsOneWidget);
    expect(find.text('Cricket'), findsOneWidget);
    expect(find.text('Indoor'), findsOneWidget);
    expect(find.text('Rs 2,500/hr'), findsOneWidget);
  });

  testWidgets('cancel dialog shows reason options and Other', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () =>
                  showBookingCancelDialog(context, booking: _booking()),
              child: const Text('Open'),
            );
          },
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Change of plans'), findsOneWidget);
    expect(find.text('Other'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(find.text('Choose a reason for cancelling.'), findsOneWidget);
    await tester.tap(find.text('Other'));
    await tester.pump();
    expect(find.text('Tell the arena why'), findsOneWidget);
  });
}
