import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_router.dart';
import '../../core/services/session_cubit.dart';
import 'cubit/profile_cubit.dart';

/// Saves or removes a venue. Ignores taps until the request finishes,
/// then shows a short confirmation.
Future<void> onVenueFavoriteTap(BuildContext context, String venueId) async {
  if (venueId.isEmpty) return;
  final profile = context.read<ProfileCubit>();
  if (profile.state.isFavoriteBusy(venueId)) return;
  final session = context.read<SessionCubit>().state;
  if (!session.isAuthenticated) {
    context.push(AppRoutes.login);
    return;
  }
  final change = await profile.toggleSavedVenue(venueId);
  if (!context.mounted) return;
  switch (change) {
    case FavoriteChange.saved:
      showAppToast(context, 'Added to favorites');
    case FavoriteChange.removed:
      showAppToast(context, 'Removed from favorites');
    case FavoriteChange.unchanged:
      break;
  }
}

void showAppToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
    ),
  );
}
