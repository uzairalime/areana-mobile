import 'package:arana360/core/consts/app_colors.dart';
import 'package:arana360/features/auth/model/user_model.dart';
import 'package:arana360/features/booking/cubit/booking_state.dart';
import 'package:arana360/features/booking/model/booking_contact.dart';
import 'package:arana360/features/booking/model/booking_profile_gate.dart';
import 'package:arana360/core/consts/app_sizes.dart';
import 'package:arana360/core/widgets/app_card.dart';
import 'package:arana360/features/booking/widgets/booking_details_form.dart';
import 'package:arana360/features/booking/widgets/booking_step_header.dart';
import 'package:arana360/features/booking/widgets/booking_sticky_bar.dart';
import 'package:arana360/features/booking/widgets/booking_summary_card.dart';
import 'package:arana360/features/booking/widgets/checkout_sections.dart';
import 'package:arana360/features/bookings/model/cancel_reasons.dart';
import 'package:arana360/features/bookings/model/user_booking.dart';
import 'package:arana360/features/bookings/widgets/booking_cancel_dialog.dart';
import 'package:arana360/features/home/model/areana_models.dart';
import 'package:arana360/features/home/model/venue.dart';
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
    expect(isBookingNext('details'), isTrue);
    expect(isBookingFlowPath('/booking/checkout'), isTrue);
    expect(isBookingFlowPath('/booking/details'), isTrue);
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

  testWidgets('booking court card shows icon type and setting only', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: VenueCourtCard(court: _court(indoor: true))),
      ),
    );
    expect(find.text('Cricket'), findsOneWidget);
    expect(find.text('Indoor'), findsOneWidget);
    expect(find.text('Court A'), findsNothing);
    expect(find.text('Rs 2,500/hr'), findsNothing);
    expect(find.byIcon(Icons.sports_cricket), findsOneWidget);
    expect(find.byIcon(Icons.house_outlined), findsOneWidget);
  });

  testWidgets('review summary shows indoor or outdoor above the sport', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingSummaryCard(
            state: BookingState(
              venue: const Venue(
                id: 'venue-1',
                name: 'Arena One',
                sport: 'Cricket',
                location: 'Lahore',
                priceFrom: 2500,
                amenities: [],
                nextSlot: '',
                heroColor: AppColors.primary,
              ),
              courts: [_court(indoor: true)],
              sports: const ['Cricket', 'Football'],
              selectedCourtId: 'court-1',
              selectedDate: '2026-12-29',
            ),
          ),
        ),
      ),
    );
    expect(find.text('Arena One'), findsOneWidget);
    expect(find.text('Slots'), findsOneWidget);
    expect(find.text('Indoor'), findsOneWidget);
    expect(find.text('Cricket'), findsOneWidget);
    expect(find.text('Football'), findsNothing);
    expect(find.text('Court A'), findsNothing);
    expect(find.text('Court'), findsNothing);
  });

  testWidgets('booking step header stays opaque over scrolled content', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingStepHeader(
            title: 'Review and confirm',
            step: 3,
            onBack: () {},
          ),
        ),
      ),
    );
    final header = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(BookingStepHeader),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = header.decoration as BoxDecoration;
    expect(decoration.color, AppColors.background);
    expect(decoration.color!.a, 1);
    expect(find.text('Review and confirm'), findsOneWidget);
    expect(find.text('Step 3 of 3'), findsOneWidget);
  });

  testWidgets('pick-slot step header matches the other booking steps', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingStepHeader(
            title: 'Choose a slot',
            step: 1,
            onBack: () {},
          ),
        ),
      ),
    );
    expect(find.text('Choose a slot'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);
  });

  testWidgets('details sheet fills the step with recap and contact together', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 520,
            width: 360,
            child: BookingDetailsSheet(
              isGuest: true,
              state: BookingState(
                venue: const Venue(
                  id: 'venue-1',
                  name: 'Arena One',
                  sport: 'Cricket',
                  location: 'Lahore',
                  priceFrom: 2500,
                  amenities: [],
                  nextSlot: '',
                  heroColor: AppColors.primary,
                ),
                courts: [_court()],
                selectedCourtId: 'court-1',
                selectedDate: '2026-12-29',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Arena One'), findsOneWidget);
    expect(find.text('Booking as a guest'), findsOneWidget);
    expect(find.text('Your details'), findsNothing);
    expect(tester.getSize(find.byType(AppCard)).height, 520);
  });

  testWidgets('review your details shows name and phone without field labels', (
    tester,
  ) async {
    var edited = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CheckoutReviewContactCard(
            user: const UserModel(
              id: 'user-1',
              name: 'Ali Khan',
              email: 'ali@example.com',
              phone: '+92 300 1234567',
            ),
            onEdit: () => edited = true,
          ),
        ),
      ),
    );
    expect(find.text('Your details'), findsOneWidget);
    expect(find.text('Name'), findsNothing);
    expect(find.text('Ali Khan'), findsOneWidget);
    expect(find.text('Mobile number'), findsNothing);
    expect(find.text('+92 300 1234567'), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pump();
    expect(edited, isTrue);
  });

  testWidgets('review payment card includes arrival note and due amount', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const CheckoutPayGroundCard(),
              CheckoutPriceCard(
                state: BookingState(
                  venue: const Venue(
                    id: 'venue-1',
                    name: 'Arena One',
                    sport: 'Cricket',
                    location: 'Lahore',
                    priceFrom: 2500,
                    amenities: [],
                    nextSlot: '',
                    heroColor: AppColors.primary,
                  ),
                  courts: [_court()],
                  selectedCourtId: 'court-1',
                  selectedDate: '2026-12-29',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Pay at ground'), findsOneWidget);
    expect(
      find.text(
        'Please arrive 10 minutes before your slot so the desk can check you in.',
      ),
      findsOneWidget,
    );
    expect(find.text('Due at ground'), findsOneWidget);
    expect(
      find.text('Nothing is charged online. The arena confirms your slot.'),
      findsOneWidget,
    );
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

  testWidgets('pick-slot sticky bar rounds the top and shows date with time', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingStickyBar(
            enabled: true,
            meta: 'Today · 19:00 – 21:00',
            total: 3240,
            ctaLabel: 'Continue',
            onPressed: () {},
          ),
        ),
      ),
    );
    expect(find.text('Today · 19:00 – 21:00'), findsOneWidget);
    expect(find.text('Sports Arena 360 Cricket'), findsNothing);
    final clip = tester.widget<ClipRRect>(find.byType(ClipRRect));
    expect(
      clip.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(AppSizes.radiusSm)),
    );
  });
}
