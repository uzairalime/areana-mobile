import 'package:arana360/features/booking/cubit/booking_state.dart';
import 'package:arana360/features/home/model/areana_models.dart';
import 'package:flutter_test/flutter_test.dart';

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
    expect(consecutiveAvailableSlots(state.slots, 600), 3);
    expect(state.isSlotInSelection(600), isTrue);
    expect(state.isSlotInSelection(660), isTrue);
    expect(state.isSlotInSelection(720), isFalse);
    expect(state.canContinue, isTrue);
    expect(state.total, 6500);
    expect(state.timeRange, contains('10:00'));
    expect(state.summaryLine, contains(state.timeRange));
    expect(state.summaryLine, isNot(contains('Court A')));
  });

  test(
    'tapping adjacent hours grows the range and tapping again unselects',
    () {
      final slots = [
        _slot(600),
        _slot(660),
        _slot(720),
        _slot(780),
        _slot(840),
      ];

      var pick = toggleSlotSelection(
        slots: slots,
        selectedStartMinutes: null,
        slotCount: 1,
        tappedStart: 660,
      );
      expect(pick, const SlotPick(startMinutes: 660, slotCount: 1));

      pick = toggleSlotSelection(
        slots: slots,
        selectedStartMinutes: pick.startMinutes,
        slotCount: pick.slotCount,
        tappedStart: 720,
      );
      expect(pick, const SlotPick(startMinutes: 660, slotCount: 2));

      pick = toggleSlotSelection(
        slots: slots,
        selectedStartMinutes: pick.startMinutes,
        slotCount: pick.slotCount,
        tappedStart: 600,
      );
      expect(pick, const SlotPick(startMinutes: 600, slotCount: 3));

      pick = toggleSlotSelection(
        slots: slots,
        selectedStartMinutes: pick.startMinutes,
        slotCount: pick.slotCount,
        tappedStart: 600,
      );
      expect(pick, const SlotPick(startMinutes: 660, slotCount: 2));

      pick = toggleSlotSelection(
        slots: slots,
        selectedStartMinutes: pick.startMinutes,
        slotCount: pick.slotCount,
        tappedStart: 720,
      );
      expect(pick, const SlotPick(startMinutes: 660, slotCount: 1));

      pick = toggleSlotSelection(
        slots: slots,
        selectedStartMinutes: pick.startMinutes,
        slotCount: pick.slotCount,
        tappedStart: 660,
      );
      expect(pick.startMinutes, isNull);
    },
  );

  test('a gap starts a new pick and a fifth hour stays unselected', () {
    final slots = [
      _slot(600),
      _slot(660),
      _slot(720),
      _slot(780),
      _slot(840),
      _slot(960),
    ];
    final capped = toggleSlotSelection(
      slots: slots,
      selectedStartMinutes: 600,
      slotCount: 4,
      tappedStart: 840,
    );
    expect(capped, const SlotPick(startMinutes: 600, slotCount: 4));

    final jumped = toggleSlotSelection(
      slots: slots,
      selectedStartMinutes: 600,
      slotCount: 2,
      tappedStart: 960,
    );
    expect(jumped, const SlotPick(startMinutes: 960, slotCount: 1));
  });

  test('unselecting a middle hour keeps the earlier consecutive hours', () {
    final slots = [_slot(600), _slot(660), _slot(720)];
    final pick = toggleSlotSelection(
      slots: slots,
      selectedStartMinutes: 600,
      slotCount: 3,
      tappedStart: 660,
    );
    expect(pick, const SlotPick(startMinutes: 600, slotCount: 1));
  });
}
