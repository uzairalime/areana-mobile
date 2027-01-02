import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/l10n/locale_cubit.dart';
import 'package:go_router/go_router.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/l10n/app_copy.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/in_app_review_service.dart';
import '../../../core/services/locator.dart';
import '../../../core/services/session_cubit.dart';
import '../../../core/services/session_state.dart';
import '../../auth/cubit/auth_repository.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_loading_handler.dart';
import '../../../core/widgets/tab_retap_refresh.dart';
import '../../dashboard/widgets/app_bottom_nav.dart';
import '../../../core/widgets/guest_auth_dialog.dart';
import '../../../core/widgets/guest_gate.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/profile_state.dart';
import '../model/profile_overview.dart';
import '../model/profile_stats.dart';
import '../widgets/profile_hub_shimmer.dart';
import '../widgets/profile_logout_dialog.dart';
import '../widgets/profile_menu_tile.dart';
import '../widgets/profile_sliver_header.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GuestGate(
      title: 'Account required',
      message: 'Log in to open your profile. Save your details once and book faster every time you play.',
      child: BlocBuilder<SessionCubit, SessionState>(
        buildWhen: (p, c) => p.user != c.user,
        builder: (context, session) {
          final cubit = getIt<ProfileCubit>()
            ..ensureLoaded()
            ..ensureSavedVenueIds();
          return BlocProvider.value(
            key: ValueKey('profile-${session.user?.id}'),
            value: cubit,
            child: const _ProfileHub(),
          );
        },
      ),
    );
  }
}

class _ProfileHub extends StatelessWidget {
  const _ProfileHub();

  Future<void> _logout(BuildContext context) async {
    final ok = await showProfileLogoutDialog(context);
    if (!ok || !context.mounted) return;
    // Server revoke + local clear, same as auth switch-account.
    // AuthRepository.logout clears locally even if the revoke fails.
    await getIt<AuthRepository>().logout();
    if (!context.mounted) return;
    context.go(AppRoutes.home);
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final ok = await showDeleteAccountDialog(context);
    if (!ok || !context.mounted) return;
    final cubit = context.read<ProfileCubit>();
    final deleted = await cubit.deleteAccount();
    if (!context.mounted) return;
    if (deleted) {
      context.go(AppRoutes.splash);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cubit.state.errorMessage.isEmpty
              ? 'Could not delete account'
              : cubit.state.errorMessage,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<ProfileCubit, ProfileState>(
        builder: (context, state) {
          final cubit = context.read<ProfileCubit>();
          final overview = state.overview;
          final sessionUser = context.read<SessionCubit>().state.user;
          final overviewUser = overview?.user;
          final user =
              overviewUser == null ||
                  (sessionUser != null &&
                      sessionUser.id == overviewUser.id &&
                      sessionUser.isProfileCompleted &&
                      !overviewUser.isProfileCompleted)
              ? sessionUser
              : overviewUser;

          return AppLoadingHandler(
            status: overview != null ? AppLoading.success : state.status,
            errorMessage: state.errorMessage,
            onRetry: cubit.load,
            loading: const ProfileHubShimmer(),
            child: user == null
                ? const SizedBox.shrink()
                : TabRetapRefresh(
                    tabIndex: AppBottomNav.accountIndex,
                    edgeOffset: MediaQuery.paddingOf(context).top,
                    onRefresh: cubit.load,
                    builder: (context, controller) {
                      return CustomScrollView(
                        controller: controller,
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                        slivers: [
                          ProfileSliverHeader(
                            user: user,
                            stats: overview?.stats ?? const ProfileStats(),
                            onEdit: () => context.push(AppRoutes.editProfile),
                            onBookings: () => context.go(AppRoutes.bookings),
                            onNotifications: () async {
                              final ok = await ensureSignedIn(
                                context,
                                reason: GuestAuthReason.notifications,
                              );
                              if (!ok || !context.mounted) return;
                              context.push(AppRoutes.notifications);
                            },
                          ),
                          SliverPadding(
                            padding: const .fromLTRB(20, 22, 20, 110),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate([
                                BlocBuilder<LocaleCubit, Locale>(
                                  builder: (context, _) => _ProfileMenus(
                                    overview: overview,
                                    onLogout: () => _logout(context),
                                    onDeleteAccount: () =>
                                        _deleteAccount(context),
                                  ),
                                ),
                              ]),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}

class _ProfileMenus extends StatelessWidget {
  const _ProfileMenus({
    required this.overview,
    required this.onLogout,
    required this.onDeleteAccount,
  });

  final ProfileOverview? overview;
  final VoidCallback onLogout;
  final VoidCallback onDeleteAccount;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        const ProfileSectionTitle('General'),
        10.h,
        ProfileMenuCard(
          children: [
            ProfileMenuTile(
              icon: Icons.favorite_border_rounded,
              label: 'My Favourite',
              trailing: overview == null
                  ? null
                  : '${overview!.stats.savedVenuesCount}',
              onTap: () => context.push(AppRoutes.savedVenues),
            ),
            ProfileMenuTile(
              icon: Icons.rate_review_outlined,
              label: 'My reviews',
              trailing: overview == null
                  ? null
                  : '${overview!.stats.reviewsCount}',
              onTap: () => context.push(AppRoutes.myReviews),
            ),
            ProfileMenuTile(
              icon: Icons.star_rounded,
              iconColor: AppColors.rating,
              label: 'Rate us',
              onTap: () {
                AppHaptics.selection();
                getIt<InAppReviewService>().openFromMenu();
              },
            ),
          ],
        ),
        22.h,
        ProfileSectionTitle(AppCopy.settings),
        10.h,
        ProfileMenuCard(
          children: [
            ProfileMenuTile(
              icon: Icons.notifications_none_rounded,
              label: AppCopy.notifications,
              onTap: () => context.push(AppRoutes.notificationSettings),
            ),
            ProfileMenuTile(
              icon: Icons.language_rounded,
              label: AppCopy.language,
              onTap: () => context.push(AppRoutes.language),
            ),
          ],
        ),
        22.h,
        ProfileSectionTitle(AppCopy.aboutApp),
        10.h,
        ProfileMenuCard(
          children: [
            ProfileMenuTile(
              icon: Icons.gavel_outlined,
              label: AppCopy.legal,
              onTap: () => context.push(AppRoutes.legal),
            ),
            ProfileMenuTile(
              icon: Icons.help_outline_rounded,
              label: AppCopy.helpSupport,
              onTap: () => context.push(AppRoutes.helpSupport),
            ),
          ],
        ),
        16.h,
        ProfileMenuCard(
          children: [
            ProfileMenuTile(
              icon: Icons.logout_rounded,
              label: AppCopy.logout,
              destructive: true,
              onTap: onLogout,
            ),
            ProfileMenuTile(
              icon: Icons.delete_outline_rounded,
              label: AppCopy.deleteAccount,
              destructive: true,
              onTap: onDeleteAccount,
            ),
          ],
        ),
        16.h,
        FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snapshot) {
            final info = snapshot.data;
            return Text(
              info == null
                  ? 'Sportivo'
                  : 'Sportivo v${info.version} (build ${info.buildNumber})',
              textAlign: .center,
              style: context.textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            );
          },
        ),
      ],
    );
  }
}
