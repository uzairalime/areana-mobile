import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/session_cubit.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/guest_auth_dialog.dart';
import '../widgets/home_body.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _onAvatarTap(BuildContext context) {
    final session = context.read<SessionCubit>().state;
    if (!session.isAuthenticated) {
      context.push(AppRoutes.login);
      return;
    }
    context.go(AppRoutes.account);
  }

  Future<void> _onMessages(BuildContext context) async {
    AppHaptics.selection();
    final ok = await ensureSignedIn(context, reason: GuestAuthReason.chat);
    if (!ok || !context.mounted) return;
    context.go(AppRoutes.messages);
  }

  Future<void> _onNotifications(BuildContext context) async {
    AppHaptics.selection();
    final ok = await ensureSignedIn(
      context,
      reason: GuestAuthReason.notifications,
    );
    if (!ok || !context.mounted) return;
    context.push(AppRoutes.notificationsSegment);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: HomeBody(
        onAvatarTap: () => _onAvatarTap(context),
        onMessages: () => _onMessages(context),
        onNotifications: () => _onNotifications(context),
      ),
    ).annotatedRegion(.dark);
  }
}
