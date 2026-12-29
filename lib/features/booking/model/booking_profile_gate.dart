import '../../../core/router/app_router.dart';

/// Google sign-in often has a name and no phone. Booking screens can
/// collect the mobile number instead of forcing the profile form first.
bool isBookingFlowPath(String path) {
  if (path == AppRoutes.pickSlot ||
      path == AppRoutes.bookingDetails ||
      path == AppRoutes.checkout ||
      path == AppRoutes.bookingConfirmed) {
    return true;
  }
  return path.startsWith('${AppRoutes.venueDetail}/') ||
      path.startsWith('${AppRoutes.courtDetail}/');
}

bool isBookingNext(String? next) {
  if (next == null || next.trim().isEmpty) return false;
  if (next == 'checkout' || next == 'details') return true;
  final uri = Uri.tryParse(next);
  final path = uri?.path.isNotEmpty == true ? uri!.path : next;
  return isBookingFlowPath(path);
}
