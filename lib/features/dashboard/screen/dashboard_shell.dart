import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/services/locator.dart';
import '../../../core/services/session_store.dart';
import '../../../core/widgets/app_exit_dialog.dart';
import '../../../core/widgets/guest_auth_dialog.dart';
import '../../../core/widgets/scroll_hide_bottom_nav.dart';
import '../../../core/widgets/tab_retap_refresh.dart';
import '../../bookings/cubit/bookings_cubit.dart';
import '../../conversations/cubit/conversations_cubit.dart';
import '../../explore/cubit/explore_cubit.dart';
import '../../notifications/cubit/notifications_cubit.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../widgets/app_bottom_nav.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  final _navVisibility = BottomNavVisibilityController();
  final _reselect = TabReselectBus();
  var _exitDialogOpen = false;

  @override
  void initState() {
    super.initState();
    if (getIt<SessionStore>().isAuthenticated) {
      getIt<ProfileCubit>().ensureLoaded();
    }
  }

  @override
  void dispose() {
    _navVisibility.dispose();
    _reselect.dispose();
    super.dispose();
  }

  StatefulNavigationShell get navigationShell => widget.navigationShell;

  void _onNavTap(int index) {
    _navVisibility.show();
    final signedIn = getIt<SessionStore>().isAuthenticated;
    if (index == AppBottomNav.chatsIndex && !signedIn) {
      unawaited(_promptGuestChat());
      return;
    }
    final current = navigationShell.currentIndex;
    final retap = index == current;
    if (!retap &&
        current == AppBottomNav.exploreIndex &&
        index != AppBottomNav.exploreIndex) {
      getIt<ExploreCubit>().resetAfterLeave();
    }
    if (retap) _reselect.ping(index);
    navigationShell.goBranch(index, initialLocation: retap);
    if (!retap) {
      if (index == AppBottomNav.bookingsIndex && signedIn) {
        getIt<BookingsCubit>().refresh();
      }
      if (index == AppBottomNav.chatsIndex && signedIn) {
        getIt<ConversationsCubit>().refresh();
      }
    }
    if (signedIn &&
        (index == AppBottomNav.homeIndex ||
            index == AppBottomNav.bookingsIndex)) {
      getIt<NotificationsCubit>().refreshUnread();
    }
  }

  Future<void> _promptGuestChat() async {
    final ok = await showGuestAuthDialog(context, reason: GuestAuthReason.chat);
    if (!ok || !mounted) return;
    navigationShell.goBranch(AppBottomNav.chatsIndex);
    getIt<ConversationsCubit>().refresh();
  }

  /// Nested screens still pop first. Tab roots return Home; Home asks to exit.
  Future<void> _handleSystemBack() async {
    if (navigationShell.currentIndex != AppBottomNav.homeIndex) {
      _navVisibility.show();
      if (navigationShell.currentIndex == AppBottomNav.exploreIndex) {
        maybeGet<ExploreCubit>()?.resetAfterLeave();
      }
      navigationShell.goBranch(AppBottomNav.homeIndex);
      return;
    }
    if (_exitDialogOpen || !mounted) return;
    _exitDialogOpen = true;
    final shouldExit = await showAppExitDialog(context);
    _exitDialogOpen = false;
    if (shouldExit && mounted) {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        unawaited(_handleSystemBack());
      },
      child: TabReselectScope(
        bus: _reselect,
        child: BottomNavVisibilityScope(
          controller: _navVisibility,
          child: Scaffold(
            backgroundColor: AppColors.background,
            extendBody: true,
            body: navigationShell,
            bottomNavigationBar: ListenableBuilder(
              listenable: _navVisibility,
              child: AppBottomNav(
                currentIndex: navigationShell.currentIndex,
                onTap: _onNavTap,
              ),
              builder: (context, child) {
                return FadeSlideBottomNav(
                  visible: _navVisibility.visible,
                  child: child!,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
