import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/enums/app_loading.dart';
import '../../../core/models/country_dial_code.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/locator.dart';
import '../../../core/services/notification/notification_service.dart';
import '../../../core/services/session_cubit.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/pkt_clock.dart';
import '../../auth/cubit/auth_repository.dart';
import '../../auth/model/user_model.dart';
import '../../bookings/cubit/bookings_repository.dart';
import '../../home/model/areana_models.dart';
import '../../home/model/venue.dart';
import '../../profile/cubit/profile_repository.dart';
import '../model/areana_booking.dart';
import '../model/booking_contact.dart';
import 'booking_repository.dart';
import 'booking_state.dart';

/// Court-first booking, like user-web: pick a court, a date, and one
/// or more consecutive slots, save name and mobile,
/// review, then confirm pay-at-venue. The server is the final guard:
/// a clash or a changed price surfaces as its 400/409 message, never
/// a local guess.
class BookingCubit extends Cubit<BookingState> {
  BookingCubit(
    this._repository,
    this._notifications, {
    this._bookings,
    this._auth,
    this._profile,
    this._session,
  }) : super(const BookingState());

  final BookingRepository _repository;
  final NotificationService _notifications;
  final BookingsRepository? _bookings;
  final AuthRepository? _auth;
  final ProfileRepository? _profile;
  final SessionCubit? _session;
  final promoController = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  CountryDialCode contactCountry = CountryDialCode.pakistan;
  int _flowId = 0;
  int _availabilityRequestId = 0;
  int _promoRequestId = 0;
  BookingEdit? _edit;
  String? _editCourtId;
  String? _contactUserId;

  Future<void> start(
    Venue venue, {
    String? preselectedCourtId,
    BookingEdit? edit,
    bool preserveEdit = false,
  }) async {
    final flowId = ++_flowId;
    _availabilityRequestId++;
    _promoRequestId++;
    if (!preserveEdit) {
      _edit = edit;
      _editCourtId = preselectedCourtId;
    }
    final activeEdit = _edit;
    final courtPreference = preselectedCourtId ?? _editCourtId;
    promoController.clear();
    _contactUserId = null;
    nameController.clear();
    phoneController.clear();
    contactCountry = CountryDialCode.pakistan;
    emit(
      BookingState(
        status: AppLoading.loading,
        venue: venue,
        payMethod: PayMethod.ground,
        selectedDate: activeEdit?.date ?? formatDate(PktClock.today()),
        editingBookingId: activeEdit?.bookingId,
        editingPending: activeEdit?.pending ?? false,
      ),
    );
    final result = await _repository.fetchVenueDetail(venue.id);
    if (isClosed || flowId != _flowId) return;
    await result.when(
      success: (detail) async {
        final courts = detail.courts;
        final selectedId =
            courtPreference != null &&
                courts.any((c) => c.id == courtPreference)
            ? courtPreference
            : (activeEdit != null
                  ? null
                  : (courts.isEmpty ? null : courts.first.id));
        final court = courts.where((item) => item.id == selectedId);
        final slotMinutes = court.isEmpty ? 60 : court.first.slotMinutes;
        final rawCount = activeEdit == null
            ? 1
            : activeEdit.durationMinutes ~/
                  (slotMinutes <= 0 ? 60 : slotMinutes);
        final slotCount = rawCount < 1 ? 1 : (rawCount > 80 ? 80 : rawCount);
        final yesterday = formatDate(PktClock.yesterday());
        final includeYesterday =
            overnightBookingOpen() || activeEdit?.date == yesterday;
        emit(
          state.copyWith(
            status: AppLoading.success,
            courts: courts,
            sports: detail.venue.sports,
            maxAdvanceDays: bookingWindowDays(detail.maxAdvanceDays),
            selectedCourtId: selectedId,
            slotCount: slotCount,
            includeYesterday: includeYesterday,
            slotsStatus: selectedId != null
                ? AppLoading.loading
                : AppLoading.initial,
            errorMessage: '',
            clearSlot: true,
            clearConfirmation: true,
            slotUpdated: false,
          ),
        );
        if (selectedId != null) await _loadAvailability();
      },
      failure: (error) {
        emit(
          state.copyWith(status: AppLoading.error, errorMessage: error.message),
        );
      },
    );
  }

  Future<void> _loadAvailability() async {
    final courtId = state.selectedCourtId;
    final date = state.selectedDate;
    if (courtId == null || date == null) return;
    final requestId = ++_availabilityRequestId;
    emit(
      _withoutPromo(
        state.copyWith(
          slotsStatus: AppLoading.loading,
          errorMessage: '',
          slots: const [],
          slotCount: state.isEditing ? state.slotCount : 1,
          clearSlot: true,
        ),
      ),
    );
    final result = await _repository.fetchAvailability(
      courtId: courtId,
      date: date,
    );
    if (isClosed || requestId != _availabilityRequestId) return;
    result.when(
      success: (availability) {
        final slots = _withCurrentBookingFree(availability.slots);
        final kept = _edit?.startMinutes;
        final keepSelection =
            kept != null &&
            slots.any((slot) => slot.startMinutes == kept && slot.available);
        var nextCount = keepSelection ? state.slotCount : 1;
        if (keepSelection) {
          final consecutive = consecutiveAvailableSlots(
            slots,
            kept,
            cap: state.isEditing ? 80 : kMaxBookableSlots,
          );
          if (consecutive > 0 && nextCount > consecutive) {
            nextCount = consecutive;
          }
        }
        emit(
          state.copyWith(
            slotsStatus: AppLoading.success,
            slots: slots,
            errorMessage: '',
            clearSlot: !keepSelection,
            selectedStartMinutes: keepSelection ? kept : null,
            slotCount: nextCount,
          ),
        );
      },
      failure: (error) {
        emit(
          state.copyWith(
            slotsStatus: AppLoading.error,
            errorMessage: error.message,
          ),
        );
      },
    );
  }

  List<AvailabilitySlot> _withCurrentBookingFree(List<AvailabilitySlot> slots) {
    final edit = _edit;
    if (edit == null || state.selectedDate != edit.date) return slots;
    final end = edit.startMinutes + edit.durationMinutes;
    return [
      for (final slot in slots)
        if (!slot.available &&
            slot.startMinutes >= edit.startMinutes &&
            slot.startMinutes < end)
          AvailabilitySlot(
            startMinutes: slot.startMinutes,
            endMinutes: slot.endMinutes,
            available: true,
            price: slot.price,
            originalPrice: slot.originalPrice,
            offerTitle: slot.offerTitle,
            peak: slot.peak,
            deal: slot.deal,
          )
        else
          slot,
    ];
  }

  Future<void> reloadAvailability() => _loadAvailability();

  Future<void> selectCourt(String id) async {
    if (state.isEditing ||
        state.confirmStatus.isLoading ||
        id == state.selectedCourtId ||
        !state.courts.any((court) => court.id == id)) {
      return;
    }
    AppHaptics.selection();
    emit(
      state.copyWith(
        selectedCourtId: id,
        slotsStatus: AppLoading.loading,
        slots: const [],
        slotCount: 1,
        clearSlot: true,
      ),
    );
    await _loadAvailability();
  }

  Future<void> selectDate(DateTime date) async {
    if (state.confirmStatus.isLoading) return;
    final day = DateTime(date.year, date.month, date.day);
    final allowed = state.dates.any((item) => item == day);
    if (!allowed) return;
    final value = formatDate(day);
    if (value == state.selectedDate) return;
    AppHaptics.selection();
    emit(
      state.copyWith(
        selectedDate: value,
        slotsStatus: AppLoading.loading,
        slots: const [],
        slotCount: 1,
        clearSlot: true,
      ),
    );
    await _loadAvailability();
  }

  void selectSlot(int startMinutes) {
    if (state.confirmStatus.isLoading) return;
    final slot = state.slots.where((s) => s.startMinutes == startMinutes);
    if (slot.isEmpty || !slot.first.available) return;

    if (state.isEditing) {
      if (startMinutes == state.selectedStartMinutes) return;
      final consecutive = consecutiveAvailableSlots(
        state.slots,
        startMinutes,
        cap: 80,
      );
      if (consecutive < state.slotCount) return;
      AppHaptics.selection();
      emit(_withoutPromo(state.copyWith(selectedStartMinutes: startMinutes)));
      return;
    }

    final next = toggleSlotSelection(
      slots: state.slots,
      selectedStartMinutes: state.selectedStartMinutes,
      slotCount: state.slotCount,
      tappedStart: startMinutes,
    );
    if (next.startMinutes == state.selectedStartMinutes &&
        next.slotCount == state.slotCount) {
      return;
    }
    AppHaptics.selection();
    emit(
      _withoutPromo(
        state.copyWith(
          selectedStartMinutes: next.startMinutes,
          slotCount: next.startMinutes == null ? 1 : next.slotCount,
          clearSlot: next.startMinutes == null,
        ),
      ),
    );
  }

  void selectPayMethod(PayMethod method) {
    if (method == state.payMethod) return;
    AppHaptics.selection();
    emit(state.copyWith(payMethod: method));
  }

  void setPromoCode(String code) {
    if (state.confirmStatus.isLoading || code == state.promoCode) return;
    emit(_withoutPromo(state.copyWith(promoCode: code)));
  }

  BookingState _withoutPromo(BookingState next) {
    _promoRequestId++;
    return next.copyWith(
      clearPromo: true,
      promoStatus: AppLoading.initial,
      promoError: '',
    );
  }

  Future<void> validatePromo() async {
    final code = state.promoCode.trim();
    final courtId = state.selectedCourtId;
    if (state.confirmStatus.isLoading || code.isEmpty || courtId == null) {
      return;
    }
    final requestId = ++_promoRequestId;
    emit(state.copyWith(promoStatus: AppLoading.loading, promoError: ''));
    final result = await _repository.validatePromo(
      code: code,
      courtId: courtId,
      slotCount: state.slotCount,
      date: state.selectedDate,
      startMinutes: state.selectedStartMinutes,
    );
    if (isClosed || requestId != _promoRequestId) return;
    result.when(
      success: (promo) {
        emit(state.copyWith(promoStatus: AppLoading.success, promo: promo));
      },
      failure: (error) {
        emit(
          state.copyWith(
            promoStatus: AppLoading.error,
            promoError: error.message,
            clearPromo: true,
          ),
        );
      },
    );
  }

  Future<bool> confirmBooking() async {
    final courtId = state.selectedCourtId;
    final date = state.selectedDate;
    final start = state.selectedStartMinutes;
    if (state.confirmStatus.isLoading ||
        state.promoStatus.isLoading ||
        courtId == null ||
        date == null ||
        start == null ||
        !state.canContinue) {
      return false;
    }
    final flowId = _flowId;
    final editingId = state.editingBookingId;
    AppHaptics.medium();
    emit(
      state.copyWith(
        confirmStatus: AppLoading.loading,
        errorMessage: '',
        slotUpdated: false,
      ),
    );
    if (editingId != null) {
      final bookings = _bookings;
      if (bookings == null) {
        emit(
          state.copyWith(
            confirmStatus: AppLoading.error,
            errorMessage: 'Could not update this booking',
          ),
        );
        return false;
      }
      final moved = await bookings.requestReschedule(
        bookingId: editingId,
        date: date,
        startMinutes: start,
      );
      if (isClosed || flowId != _flowId) return false;
      return moved.when(
        success: (_) {
          AppHaptics.success();
          emit(
            state.copyWith(
              confirmStatus: AppLoading.success,
              slotUpdated: true,
              errorMessage: '',
              clearConfirmation: true,
            ),
          );
          return true;
        },
        failure: (error) {
          emit(
            state.copyWith(
              confirmStatus: AppLoading.error,
              errorMessage: error.message,
            ),
          );
          return false;
        },
      );
    }
    final result = await _repository.confirmBooking(
      courtId: courtId,
      date: date,
      startMinutes: start,
      slotCount: state.slotCount,
      promoCode: state.promoCode.trim().isEmpty ? null : state.promoCode.trim(),
      // User-web price guard: the server 400s with the new total if
      // the price moved since the player saw it, instead of booking
      // silently at a new price.
      expectedTotal: state.total,
    );
    if (isClosed || flowId != _flowId) return false;
    return result.when(
      success: (confirmation) {
        AppHaptics.success();
        emit(
          state.copyWith(
            confirmStatus: AppLoading.success,
            confirmation: confirmation,
            errorMessage: '',
          ),
        );
        unawaited(
          maybeGet<AnalyticsService>()?.logBookingConfirmed(
            venueId: confirmation.venueId,
            courtId: confirmation.courtId,
          ),
        );
        unawaited(
          _notifications.show(
            type: .booking,
            title: 'Booking confirmed',
            body:
                '${confirmation.courtName} at ${confirmation.venueName}, '
                '${confirmation.dateLabel} ${confirmation.timeLabel}.',
            link: '/bookings',
            id: confirmation.code,
          ),
        );
        return true;
      },
      failure: (error) {
        emit(
          state.copyWith(
            confirmStatus: AppLoading.error,
            errorMessage: error.message,
          ),
        );
        return false;
      },
    );
  }

  Future<ShareResult?> loadShare() async {
    final confirmation = state.confirmation;
    if (confirmation == null) return null;
    final result = await _repository.shareBooking(confirmation.id);
    if (isClosed || state.confirmation?.id != confirmation.id) return null;
    return result.when(
      success: (share) {
        emit(state.copyWith(share: share));
        return share;
      },
      failure: (_) => null,
    );
  }

  void clearConfirmError() {
    if (state.errorMessage.isEmpty && !state.confirmStatus.isError) return;
    emit(state.copyWith(confirmStatus: AppLoading.initial, errorMessage: ''));
  }

  /// Fill the details form from the signed-in player once per user.
  void syncContactFromUser(UserModel user) {
    if (_contactUserId == user.id) return;
    _contactUserId = user.id;
    contactCountry = CountryDialCode.fromPhone(user.phone);
    nameController.text = user.name;
    phoneController.text = CountryDialCode.nationalNumber(
      user.phone,
      contactCountry,
    );
  }

  void setContactCountry(CountryDialCode country) {
    contactCountry = country;
  }

  String get composedPhone => contactCountry.compose(phoneController.text);

  /// Persist name and mobile before review. Unchanged complete profiles
  /// skip the network. Incomplete Google profiles use complete-profile,
  /// with a PATCH fallback on 409.
  Future<void> saveContact() async {
    if (state.contactStatus.isLoading) return;
    if (!(formKey.currentState?.validate() ?? false)) return;

    final name = nameController.text.trim();
    final phone = composedPhone;
    final issue = bookingContactIssue(name, phone);
    if (issue != null) return;

    final session = _session;
    final auth = _auth;
    final profile = _profile;
    final user = session?.state.user;
    if (session == null ||
        auth == null ||
        profile == null ||
        user == null ||
        !session.state.isAuthenticated) {
      emit(
        state.copyWith(
          contactStatus: AppLoading.error,
          errorMessage: 'Please sign in to save your details.',
        ),
      );
      return;
    }

    final incomplete = !user.isProfileCompleted;
    final changed = bookingContactChanged(
      name: name,
      phone: phone,
      currentName: user.name,
      currentPhone: user.phone,
    );
    if (!incomplete && !changed) {
      emit(state.copyWith(contactStatus: AppLoading.success, errorMessage: ''));
      return;
    }

    emit(state.copyWith(contactStatus: AppLoading.loading, errorMessage: ''));
    String? saveError;
    if (incomplete) {
      final result = await auth.completeProfile(name: name, phone: phone);
      if (isClosed) return;
      final error = result.errorOrNull;
      if (error != null && error.statusCode == 409) {
        final fallback = await profile.updateProfile(name: name, phone: phone);
        if (isClosed) return;
        saveError = fallback.errorOrNull?.message;
      } else {
        saveError = error?.message;
      }
    } else {
      final result = await profile.updateProfile(name: name, phone: phone);
      if (isClosed) return;
      saveError = result.errorOrNull?.message;
    }
    if (saveError != null) {
      emit(
        state.copyWith(
          contactStatus: AppLoading.error,
          errorMessage: saveError.isEmpty
              ? 'Could not save your info'
              : saveError,
        ),
      );
      return;
    }
    emit(state.copyWith(contactStatus: AppLoading.success, errorMessage: ''));
  }

  void clearContactStatus() {
    if (state.contactStatus.isInitial &&
        (state.confirmStatus.isError || state.errorMessage.isEmpty)) {
      return;
    }
    emit(
      state.copyWith(
        contactStatus: AppLoading.initial,
        errorMessage: state.confirmStatus.isError ? state.errorMessage : '',
      ),
    );
  }

  @override
  Future<void> close() {
    promoController.dispose();
    nameController.dispose();
    phoneController.dispose();
    return super.close();
  }
}
