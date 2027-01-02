import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/booking/cubit/booking_cubit.dart';
import '../../features/booking/cubit/booking_state.dart';
import '../../features/home/model/venue.dart';
import '../router/app_router.dart';
import '../services/locator.dart';
import 'app_haptics.dart';

/// Single entry for venue → detail / book-slot flows.
abstract final class VenueNavigation {
  static void openDetail(
    BuildContext context,
    Venue venue, {
    bool replace = false,
  }) {
    AppHaptics.selection();
    final location = '${AppRoutes.venueDetail}/${venue.id}';
    if (replace) {
      context.pushReplacement(location, extra: venue);
      return;
    }
    context.push(location, extra: venue);
  }

  /// Skips detail — starts availability load and opens pick-slot → details → review → confirm.
  static void openBookSlot(
    BuildContext context,
    Venue venue, {
    String? preselectedCourtId,
    BookingEdit? edit,
  }) {
    AppHaptics.medium();
    getIt<BookingCubit>().start(
      venue,
      preselectedCourtId: preselectedCourtId,
      edit: edit,
    );
    context.push(AppRoutes.pickSlot);
  }

  static void openCourtDetail(BuildContext context, String courtId) {
    AppHaptics.selection();
    context.push('${AppRoutes.courtDetail}/$courtId');
  }

  /// Slot, details, checkout, and the confirmation ticket. Venue and
  /// court pages stay outside this funnel so back can land on them.
  static bool isBookingFunnelPath(String path) {
    return path == AppRoutes.pickSlot ||
        path == AppRoutes.bookingDetails ||
        path == AppRoutes.checkout ||
        path == AppRoutes.bookingConfirmed;
  }

  /// After a new booking, drop the funnel and put the ticket on the
  /// venue or court the player booked from. Uses [GoRouter] directly
  /// because checkout is popped before the ticket is pushed.
  static void showConfirmed(BuildContext context, {Venue? venue}) {
    final router = GoRouter.of(context);
    venue ??= _bookingVenue();
    _popBookingFunnel(router);
    _ensureArenaUnderTicket(router, venue);
    router.push(AppRoutes.bookingConfirmed);
  }

  /// System back from the ticket. Prefer the venue or court already
  /// under it; otherwise open that arena instead of the home tab.
  static void leaveConfirmed(BuildContext context, {Venue? venue}) {
    final router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
      return;
    }
    venue ??= _bookingVenue();
    if (venue != null && venue.id.isNotEmpty) {
      router.go(AppRoutes.home);
      router.push('${AppRoutes.venueDetail}/${venue.id}', extra: venue);
      return;
    }
    router.go(AppRoutes.home);
  }

  static Venue? _bookingVenue() {
    if (!getIt.isRegistered<BookingCubit>()) return null;
    return getIt<BookingCubit>().state.venue;
  }

  static void _popBookingFunnel(GoRouter router) {
    while (router.canPop() && isBookingFunnelPath(router.state.uri.path)) {
      router.pop();
    }
  }

  static bool _isArenaPath(String path) {
    return path.startsWith('${AppRoutes.venueDetail}/') ||
        path.startsWith('${AppRoutes.courtDetail}/');
  }

  static void _ensureArenaUnderTicket(GoRouter router, Venue? venue) {
    final path = router.state.uri.path;
    if (_isArenaPath(path)) return;
    if (venue == null || venue.id.isEmpty) return;
    if (isBookingFunnelPath(path)) {
      router.go(AppRoutes.home);
    }
    router.push('${AppRoutes.venueDetail}/${venue.id}', extra: venue);
  }
}
