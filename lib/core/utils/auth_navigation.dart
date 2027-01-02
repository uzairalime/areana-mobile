import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../router/app_router.dart';
import '../services/locator.dart';
import '../../features/profile/cubit/profile_cubit.dart';

abstract final class AuthNavigation {
  static String? nextOf(BuildContext context) {
    return GoRouterState.of(context).uri.queryParameters['next'];
  }

  /// After access_token is stored: refresh profile, then route to
  /// home, booking details, or checkout.
  static void afterAuthSuccess(BuildContext context, {String? next}) {
    unawaited(getIt<ProfileCubit>().load());
    final target = next ?? nextOf(context);
    switch (target) {
      case 'details':
        context.go(AppRoutes.bookingDetails);
      case 'checkout':
        context.go(AppRoutes.checkout);
      case 'home':
        context.go(AppRoutes.home);
      default:
        final uri = target == null ? null : Uri.tryParse(target);
        if (uri != null &&
            !uri.hasScheme &&
            !uri.hasAuthority &&
            uri.path.startsWith('/') &&
            uri.path != AppRoutes.auth &&
            uri.path != AppRoutes.splash) {
          context.go(uri.toString());
        } else {
          context.go(AppRoutes.home);
        }
    }
  }
}
