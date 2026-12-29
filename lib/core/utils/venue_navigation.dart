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
}
