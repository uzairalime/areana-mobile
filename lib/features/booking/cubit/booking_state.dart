import 'package:equatable/equatable.dart';

import '../../../core/enums/app_loading.dart';
import '../../home/model/areana_models.dart';
import '../../home/model/venue.dart';
import '../model/areana_booking.dart';

/// Launch payment is pay-at-venue only (user-web). The enum is kept
/// for the checkout UI's single ground option.
enum PayMethod { ground, online }

String _fmtMinutes(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
}

String formatDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime? parseBookingDate(String? value) {
  if (value == null || value.length < 10) return null;
  final parts = value.split('-');
  if (parts.length < 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  return DateTime(year, month, day);
}

/// Venue `maxAdvanceDays`, clamped the same way as the player web.
const int kBookingWindowCap = 30;

int bookingWindowDays(int? maxAdvanceDays) {
  final days = maxAdvanceDays ?? 14;
  if (days < 1) return 1;
  if (days > kBookingWindowCap) return kBookingWindowCap;
  return days;
}

/// Today through [maxAdvanceDays] days ahead, inclusive. A 14-day venue
/// still has slots on day 14, so that last date stays selectable.
List<DateTime> bookableDates(int maxAdvanceDays, {DateTime? from}) {
  final now = from ?? DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final count = bookingWindowDays(maxAdvanceDays) + 1;
  return [
    for (var i = 0; i < count; i++)
      DateTime(start.year, start.month, start.day + i),
  ];
}

/// An existing booking whose date and start time are being moved.
/// Court and duration stay on that booking.
class BookingEdit {
  const BookingEdit({
    required this.bookingId,
    required this.date,
    required this.startMinutes,
    required this.durationMinutes,
  });

  final String bookingId;
  final String date;
  final int startMinutes;
  final int durationMinutes;
}

class BookingState extends Equatable {
  const BookingState({
    this.status = AppLoading.initial,
    this.slotsStatus = AppLoading.initial,
    this.contactStatus = AppLoading.initial,
    this.confirmStatus = AppLoading.initial,
    this.errorMessage = '',
    this.venue,
    this.courts = const [],
    this.sports = const [],
    this.maxAdvanceDays = 14,
    this.selectedCourtId,
    this.selectedDate,
    this.slots = const [],
    this.selectedStartMinutes,
    this.slotCount = 1,
    this.payMethod = PayMethod.ground,
    this.promoCode = '',
    this.promo,
    this.promoError = '',
    this.promoStatus = AppLoading.initial,
    this.confirmation,
    this.share,
    this.editingBookingId,
    this.slotUpdated = false,
  });

  final AppLoading status;

  /// Availability for the selected court/date. Date and court changes
  /// shimmer only the slot grid, not the whole pick-slot page.
  final AppLoading slotsStatus;

  /// Saving name and mobile on the details step.
  final AppLoading contactStatus;
  final AppLoading confirmStatus;
  final String errorMessage;
  final Venue? venue;
  final List<AreanaCourt> courts;

  /// Sports from the venue detail. Courts fill any the venue row omitted.
  final List<String> sports;

  /// How many days ahead this venue accepts a booking, from the API.
  final int maxAdvanceDays;
  final String? selectedCourtId;

  /// `YYYY-MM-DD`, server format for availability + booking create.
  final String? selectedDate;
  final List<AvailabilitySlot> slots;
  final int? selectedStartMinutes;
  final int slotCount;
  final PayMethod payMethod;
  final String promoCode;
  final PromoPreview? promo;
  final String promoError;
  final AppLoading promoStatus;
  final BookingConfirmation? confirmation;
  final ShareResult? share;

  /// Set while Update slot is moving this booking instead of creating one.
  final String? editingBookingId;

  /// The reschedule request was saved on [editingBookingId].
  final bool slotUpdated;

  bool get isEditing => editingBookingId != null;

  AreanaCourt? get selectedCourt {
    for (final court in courts) {
      if (court.id == selectedCourtId) return court;
    }
    return null;
  }

  AvailabilitySlot? get selectedSlot {
    for (final slot in slots) {
      if (slot.startMinutes == selectedStartMinutes) return slot;
    }
    return null;
  }

  /// Consecutive slots from the selection, for the total. If any of
  /// them is unavailable the selection is not bookable (the server
  /// is the final guard and will 409 on a clash).
  List<AvailabilitySlot> get selectedSlots {
    final start = selectedStartMinutes;
    if (start == null) return const [];
    final result = <AvailabilitySlot>[];
    final slotMinutes = selectedCourt?.slotMinutes ?? 60;
    final byStart = <int, AvailabilitySlot>{};
    for (final slot in slots) {
      byStart.putIfAbsent(slot.startMinutes, () => slot);
    }
    for (var i = 0; i < slotCount; i++) {
      final found = byStart[start + i * slotMinutes];
      if (found == null) return const [];
      result.add(found);
    }
    return result;
  }

  bool get selectedSlotsAvailable {
    final selected = selectedSlots;
    return selected.length == slotCount &&
        selected.every((slot) => slot.available);
  }

  bool get canContinue =>
      selectedCourt != null &&
      selectedDate != null &&
      selectedStartMinutes != null &&
      selectedSlotsAvailable;

  int get grossTotal => selectedSlots.fold(0, (sum, slot) => sum + slot.price);

  int get originalTotal => selectedSlots.fold(
    0,
    (sum, slot) => sum + (slot.originalPrice ?? slot.price),
  );

  int get offerSaving {
    final saved = originalTotal - grossTotal;
    return saved < 0 ? 0 : saved;
  }

  String? get offerTitle {
    for (final slot in selectedSlots) {
      final title = slot.offerTitle?.trim();
      if (title != null && title.isNotEmpty) return title;
    }
    return null;
  }

  int get discount => promo?.discount ?? 0;

  int get total {
    final amount = grossTotal - discount;
    return amount < 0 ? 0 : amount;
  }

  String get summaryLine {
    final date = selectedDate ?? '';
    final slot = selectedSlot;
    if (date.isEmpty || slot == null) return '';
    return '$date · ${slot.label}';
  }

  String get timeRange {
    final slot = selectedSlot;
    if (slot == null) return '—';
    final end =
        slot.startMinutes + slotCount * (selectedCourt?.slotMinutes ?? 60);
    return '${_fmtMinutes(slot.startMinutes)} – ${_fmtMinutes(end)}';
  }

  BookingState copyWith({
    AppLoading? status,
    AppLoading? slotsStatus,
    AppLoading? contactStatus,
    AppLoading? confirmStatus,
    String? errorMessage,
    Venue? venue,
    List<AreanaCourt>? courts,
    List<String>? sports,
    int? maxAdvanceDays,
    String? selectedCourtId,
    String? selectedDate,
    List<AvailabilitySlot>? slots,
    int? selectedStartMinutes,
    int? slotCount,
    PayMethod? payMethod,
    String? promoCode,
    PromoPreview? promo,
    String? promoError,
    AppLoading? promoStatus,
    BookingConfirmation? confirmation,
    ShareResult? share,
    String? editingBookingId,
    bool? slotUpdated,
    bool clearSlot = false,
    bool clearPromo = false,
    bool clearConfirmation = false,
    bool clearEditing = false,
  }) {
    return BookingState(
      status: status ?? this.status,
      slotsStatus: slotsStatus ?? this.slotsStatus,
      contactStatus: contactStatus ?? this.contactStatus,
      confirmStatus: confirmStatus ?? this.confirmStatus,
      errorMessage: errorMessage ?? this.errorMessage,
      venue: venue ?? this.venue,
      courts: courts ?? this.courts,
      sports: sports ?? this.sports,
      maxAdvanceDays: maxAdvanceDays ?? this.maxAdvanceDays,
      selectedCourtId: selectedCourtId ?? this.selectedCourtId,
      selectedDate: selectedDate ?? this.selectedDate,
      slots: slots ?? this.slots,
      selectedStartMinutes: clearSlot
          ? null
          : selectedStartMinutes ?? this.selectedStartMinutes,
      slotCount: slotCount ?? this.slotCount,
      payMethod: payMethod ?? this.payMethod,
      promoCode: promoCode ?? this.promoCode,
      promo: clearPromo ? null : promo ?? this.promo,
      promoError: promoError ?? this.promoError,
      promoStatus: promoStatus ?? this.promoStatus,
      confirmation: clearConfirmation
          ? null
          : confirmation ?? this.confirmation,
      share: share ?? this.share,
      editingBookingId: clearEditing
          ? null
          : editingBookingId ?? this.editingBookingId,
      slotUpdated: slotUpdated ?? this.slotUpdated,
    );
  }

  @override
  List<Object?> get props => [
    status,
    slotsStatus,
    contactStatus,
    confirmStatus,
    errorMessage,
    venue,
    courts,
    sports,
    maxAdvanceDays,
    selectedCourtId,
    selectedDate,
    slots,
    selectedStartMinutes,
    slotCount,
    payMethod,
    promoCode,
    promo,
    promoError,
    promoStatus,
    confirmation,
    share,
    editingBookingId,
    slotUpdated,
  ];
}
