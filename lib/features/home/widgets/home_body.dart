import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/locator.dart';
import '../../../core/services/session_cubit.dart';
import '../../../core/services/session_state.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/venue_navigation.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/venue_favorite.dart';
import '../../profile/cubit/profile_state.dart';
import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import '../../../core/widgets/pagination_loader.dart';
import '../../../core/widgets/scroll_hide_bottom_nav.dart';
import '../../../core/widgets/tab_retap_refresh.dart';
import '../../dashboard/widgets/app_bottom_nav.dart';
import '../model/sport_game.dart';
import '../model/venue.dart';
import 'court_filter_sheet.dart';
import 'home_near_me_section.dart';
import 'home_offers_section.dart';
import 'home_sticky_search.dart';
import 'venue_card.dart';
import 'venue_card_shimmer.dart';

class HomeBody extends StatefulWidget {
  const HomeBody({
    super.key,
    required this.onAvatarTap,
    required this.onMessages,
    required this.onNotifications,
  });

  final VoidCallback onAvatarTap;
  final VoidCallback onMessages;
  final VoidCallback onNotifications;

  @override
  State<HomeBody> createState() => _HomeBodyState();
}

class _HomeBodyState extends State<HomeBody> {
  late final ProfileCubit _profileCubit;
  bool _hydrationScheduled = false;

  @override
  void initState() {
    super.initState();
    _profileCubit = getIt<ProfileCubit>();
    _scheduleSavedVenues();
  }

  void _scheduleSavedVenues() {
    if (_hydrationScheduled) return;
    _hydrationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _hydrationScheduled = false;
      if (mounted && !_profileCubit.isClosed) {
        _profileCubit.ensureSavedVenueIds();
        _profileCubit.ensureLoaded();
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _onFavorite(BuildContext context, Venue venue) {
    return onVenueFavoriteTap(context, venue.id);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SessionCubit, SessionState>(
      listenWhen: (previous, current) =>
          previous.user?.id != current.user?.id ||
          previous.isAuthenticated != current.isAuthenticated,
      listener: (context, state) => _scheduleSavedVenues(),
      child: BlocProvider.value(
        value: _profileCubit,
        child: BlocBuilder<HomeCubit, HomeState>(
          buildWhen: (previous, current) =>
              previous.status != current.status ||
              previous.venues != current.venues ||
              previous.hasMore != current.hasMore ||
              previous.isLoadingMore != current.isLoadingMore ||
              previous.errorMessage != current.errorMessage ||
              previous.sports != current.sports ||
              previous.selectedSportId != current.selectedSportId ||
              previous.filter != current.filter ||
              previous.offers != current.offers,
          builder: (context, state) {
            final cubit = context.read<HomeCubit>();

            return TabRetapRefresh(
              tabIndex: AppBottomNav.homeIndex,
              edgeOffset: HomeChromeDelegate.expandedExtent(
                MediaQuery.paddingOf(context).top,
              ),
              onRefresh: cubit.refresh,
              builder: (context, scrollController) {
                return ScrollHideBottomNav(
                  child: CustomScrollView(
                    controller: scrollController,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    slivers: [
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: HomeChromeDelegate(
                          topInset: MediaQuery.paddingOf(context).top,
                          onAvatarTap: widget.onAvatarTap,
                          onMessages: widget.onMessages,
                          onNotifications: widget.onNotifications,
                          onSearchTap: () {
                            AppHaptics.selection();
                            context.push(AppRoutes.search);
                          },
                          filterCount: state.filter.activeCount,
                          onFilter: () async {
                            final catalog = state.sports
                                .where((sport) => !sport.isAll)
                                .toList();
                            final next = await showCourtFilterSheet(
                              context,
                              initial: state.filter,
                              sports: catalog.isEmpty
                                  ? SportGame.defaults
                                        .where((sport) => !sport.isAll)
                                        .toList()
                                  : catalog,
                            );
                            if (next == null || !context.mounted) return;
                            await cubit.applyFilter(next);
                          },
                        ),
                      ),
                      if (state.status.isLoading)
                        const SliverPadding(
                          padding: .fromLTRB(
                            AppSizes.pagePadding,
                            AppSizes.spaceLg,
                            AppSizes.pagePadding,
                            110,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: VenueCardShimmerList(),
                          ),
                        )
                      else if (state.status.isError)
                        SliverPadding(
                          padding: const .fromLTRB(
                            AppSizes.pagePadding,
                            AppSizes.spaceLg,
                            AppSizes.pagePadding,
                            110,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              children: [
                                Text(
                                  state.errorMessage,
                                  textAlign: .center,
                                  style: context.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                                12.h,
                                TextButton(
                                  onPressed: cubit.load,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      else ...[
                        SliverPadding(
                          padding: const .fromLTRB(
                            AppSizes.pagePadding,
                            AppSizes.spaceLg,
                            AppSizes.pagePadding,
                            0,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: HomeNearMeSection(venues: state.venues),
                          ),
                        ),
                        if (state.offers.isNotEmpty)
                          SliverPadding(
                            padding: const .fromLTRB(
                              AppSizes.pagePadding,
                              AppSizes.spaceLg,
                              AppSizes.pagePadding,
                              0,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: HomeOffersSection(offers: state.offers),
                            ),
                          ),
                        SliverPadding(
                          padding: const .fromLTRB(
                            AppSizes.pagePadding,
                            AppSizes.spaceLg,
                            AppSizes.pagePadding,
                            0,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Material(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(16),
                              child: ListTile(
                                title: const Text(
                                  'Sports shop',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                                subtitle: const Text('Gear from local shops. You pay the shop.'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => context.push(AppRoutes.shop),
                              ),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const .fromLTRB(
                            AppSizes.pagePadding,
                            AppSizes.spaceLg,
                            AppSizes.pagePadding,
                            10,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Text(
                              'Popular venues',
                              style: context.textTheme.titleMedium?.copyWith(
                                fontWeight: .w800,
                              ),
                            ),
                          ),
                        ),
                        if (state.venues.isEmpty)
                          SliverPadding(
                            padding: const .fromLTRB(
                              AppSizes.pagePadding,
                              4,
                              AppSizes.pagePadding,
                              110,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: _HomeVenuesEmpty(
                                filtered: !state.filter.isEmpty,
                                onAction: () {
                                  AppHaptics.selection();
                                  if (state.filter.isEmpty) {
                                    cubit.refresh();
                                    return;
                                  }
                                  cubit.applyFilter(state.filter.cleared());
                                },
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const .fromLTRB(
                              AppSizes.pagePadding,
                              0,
                              AppSizes.pagePadding,
                              110,
                            ),
                            sliver: SliverList.separated(
                              itemCount:
                                  state.venues.length +
                                  (state.hasMore ? 1 : 0),
                              separatorBuilder: (_, _) => AppSizes.spaceMd.h,
                              itemBuilder: (context, index) {
                                if (index >= state.venues.length) {
                                  return PaginationLoader(
                                    pageKey: state.page,
                                    enabled: !state.isLoadingMore,
                                    errorMessage: state.errorMessage,
                                    onLoadMore: cubit.loadMore,
                                  );
                                }
                                final venue = state.venues[index];
                                return BlocBuilder<ProfileCubit, ProfileState>(
                                  buildWhen: (p, c) =>
                                      p.isVenueSaved(venue.id) !=
                                      c.isVenueSaved(venue.id),
                                  builder: (context, profile) {
                                    return VenueCard(
                                      venue: venue,
                                      isFavorite: profile.isVenueSaved(
                                        venue.id,
                                      ),
                                      onFavoriteTap: () =>
                                          _onFavorite(context, venue),
                                      onOpen: () => VenueNavigation.openDetail(
                                        context,
                                        venue,
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                      ],
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Shown under Popular venues when the list has nothing to book.
class _HomeVenuesEmpty extends StatelessWidget {
  const _HomeVenuesEmpty({required this.filtered, required this.onAction});

  final bool filtered;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final title = filtered ? 'No venues match' : 'No venues yet';
    final body = filtered
        ? 'Nothing fits these filters. Clear them to see courts you can book.'
        : 'Courts will show up here as soon as they are available.';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.outline),
      ),
      child: Padding(
        padding: const .fromLTRB(20, 28, 20, 24),
        child: Column(
          children: [
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.primarySoft,
                shape: .circle,
              ),
              child: SizedBox(
                width: 64,
                height: 64,
                child: Icon(
                  filtered ? Icons.tune_rounded : Icons.stadium_outlined,
                  color: AppColors.primary,
                  size: 28,
                ),
              ),
            ),
            16.h,
            Text(
              title,
              textAlign: .center,
              style: context.textTheme.titleMedium?.copyWith(
                fontWeight: .w800,
              ),
            ),
            8.h,
            Text(
              body,
              textAlign: .center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            20.h,
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                minimumSize: const Size(0, 44),
                padding: const .symmetric(horizontal: 22),
                shape: const StadiumBorder(),
                textStyle: context.textTheme.labelLarge?.copyWith(
                  fontWeight: .w800,
                ),
              ),
              child: Text(filtered ? 'Clear filters' : 'Refresh'),
            ),
          ],
        ),
      ),
    );
  }
}
