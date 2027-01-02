import 'package:arana360/features/booking/cubit/booking_state.dart';
import 'package:arana360/features/booking/widgets/pick_slot_sections.dart';
import 'package:arana360/features/home/model/areana_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

AvailabilitySlot _slot(int start, {bool available = true, int price = 3000}) {
  return AvailabilitySlot(
    startMinutes: start,
    endMinutes: start + 60,
    available: available,
    price: price,
  );
}

AreanaCourt _court() => const AreanaCourt(
  id: 'court-1',
  venueId: 'venue-1',
  name: 'Court A',
  sport: 'Cricket',
  slotMinutes: 60,
  pricePerHour: 3000,
);

void main() {
  test('consecutive slots stop at a booked hour, a gap, or four slots', () {
    final open = [_slot(600), _slot(660), _slot(720), _slot(780), _slot(840)];
    expect(consecutiveAvailableSlots(open, 600), 4);

    final blocked = [_slot(600), _slot(660), _slot(720, available: false)];
    expect(consecutiveAvailableSlots(blocked, 600), 2);

    final gapped = [
      _slot(600),
      AvailabilitySlot(
        startMinutes: 720,
        endMinutes: 780,
        available: true,
        price: 3000,
      ),
    ];
    expect(consecutiveAvailableSlots(gapped, 600), 1);
  });

  test('a two-slot pick covers both hours and the combined total', () {
    final state = BookingState(
      courts: [_court()],
      selectedCourtId: 'court-1',
      selectedDate: '2026-12-29',
      selectedStartMinutes: 600,
      slotCount: 2,
      slots: [_slot(600, price: 3000), _slot(660, price: 3500), _slot(720)],
    );
    expect(state.maxConsecutiveSlots, 3);
    expect(state.isSlotInSelection(600), isTrue);
    expect(state.isSlotInSelection(660), isTrue);
    expect(state.isSlotInSelection(720), isFalse);
    expect(state.canContinue, isTrue);
    expect(state.total, 6500);
    expect(state.timeRange, contains('10:00'));
  });

  testWidgets('duration chips list consecutive hours after a slot is picked', (
    tester,
  ) async {
    final state = BookingState(
      courts: [_court()],
      selectedCourtId: 'court-1',
      selectedStartMinutes: 600,
      slots: [_slot(600), _slot(660), _slot(720)],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PickSlotDuration(state: state)),
      ),
    );
    expect(find.text('Duration'), findsOneWidget);
    expect(find.text('1 × 60 min'), findsOneWidget);
    expect(find.text('2 × 60 min'), findsOneWidget);
    expect(find.text('3 × 60 min'), findsOneWidget);
    expect(find.text('4 × 60 min'), findsNothing);
  });
}
