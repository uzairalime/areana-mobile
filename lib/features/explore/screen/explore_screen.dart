import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/locator.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/venue_map_clustering.dart';
import '../../../core/utils/venue_navigation.dart';
import '../../../core/widgets/app_loading_handler.dart';
import '../../../core/widgets/scroll_hide_bottom_nav.dart';
import '../../../core/widgets/tab_retap_refresh.dart';
import '../../dashboard/widgets/app_bottom_nav.dart';
import '../../home/model/sport_game.dart';
import '../../home/model/venue.dart';
import '../../home/widgets/court_filter_sheet.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../cubit/explore_cubit.dart';
import '../cubit/explore_state.dart';
import '../model/explore_models.dart';
import '../widgets/explore_header.dart';
import '../widgets/explore_map_panel.dart';
import '../widgets/explore_venue_tile.dart';
import '../widgets/explore_venue_tile_shimmer.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final PageController _pageController;
  late final ProfileCubit _profileCubit;
  final _searchShrink = ValueNotifier<double>(0);
  var _ignoreTabSync = false;
  var _refreshing = false;
  var _grid = true;

  @override
  void initState() {
    super.initState();
    final initialTab = context.read<ExploreCubit>().state.pageTab.index;
    _pageController = PageController(initialPage: initialTab);
    _profileCubit = getIt<ProfileCubit>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _profileCubit.isClosed) return;
      _profileCubit.ensureSavedVenueIds();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _searchShrink.dispose();
    super.dispose();
  }

  void _onSearchShrink(double offset) {
    if (!mounted || (_searchShrink.value - offset).abs() < 0.5) return;
    _searchShrink.value = offset;
  }

  Future<void> _openSearch() async {
    AppHaptics.selection();
    await context.push(AppRoutes.search);
  }

  Future<void> _openFilter(ExploreCubit cubit) async {
    final next = await showCourtFilterSheet(
      context,
      initial: cubit.state.filter,
      sports: SportGame.defaults.where((sport) => !sport.isAll).toList(),
    );
    if (next == null || !mounted) return;
    cubit.applyFilter(next);
  }

  void _onPageTab(ExploreCubit cubit, ExplorePageTab tab) {
    if (tab == cubit.state.pageTab) return;
    BottomNavVisibilityScope.maybeOf(context)?.show();
    _ignoreTabSync = true;
    cubit.setPageTab(tab);
    _ignoreTabSync = false;
    _goToPage(tab.index, animate: true);
  }

  void _goToPage(int index, {required bool animate}) {
    void move() {
      if (!mounted || !_pageController.hasClients) return;
      if (_pageController.page?.round() == index) return;
      if (animate) {
        _pageController.animateToPage(
          index,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeInOut,
        );
      } else {
        _pageController.jumpToPage(index);
      }
    }

    if (_pageController.hasClients) {
      move();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => move());
    }
  }

  void _openDetail(BuildContext context, Venue venue) {
    VenueNavigation.openDetail(context, venue);
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _profileCubit,
      child: BlocListener<ExploreCubit, ExploreState>(
        listenWhen: (p, c) => p.pageTab != c.pageTab,
        listener: (context, state) {
          if (_ignoreTabSync) return;
          _goToPage(state.pageTab.index, animate: false);
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: BlocBuilder<ExploreCubit, ExploreState>(
              buildWhen: (p, c) =>
                  p.status != c.status ||
                  p.errorMessage != c.errorMessage ||
                  p.venues != c.venues ||
                  p.mapVenues != c.mapVenues ||
                  p.search != c.search ||
                  p.selectedSportId != c.selectedSportId ||
                  p.filter != c.filter ||
                  p.pageTab != c.pageTab ||
                  p.showBackToOrigin != c.showBackToOrigin ||
                  p.cameraFitNonce != c.cameraFitNonce,
              builder: (context, state) {
                final cubit = context.read<ExploreCubit>();
                final venues = state.visibleVenues;

                // Keep PageView mounted so PageController stays attached
                // (Venues/Map taps during load must not crash).
                return Stack(
                  children: [
                    PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      onPageChanged: (index) {
                        cubit.setPageTab(ExplorePageTab.values[index]);
                      },
                      children: [
                        _VenuesList(
                          status: state.status,
                          errorMessage: state.errorMessage,
                          grid: _grid,
                          onRetry: cubit.load,
                          venues: venues,
                          onSearchShrink: _onSearchShrink,
                          onRefresh: cubit.refresh,
                          onBusy: (busy) {
                            if (_refreshing == busy || !mounted) return;
                            setState(() => _refreshing = busy);
                          },
                          onTap: (venue) => _openDetail(context, venue),
                        ),
                        Stack(
                          children: [
                            _LazyMapPage(
                              active: state.pageTab == .map,
                              status: state.status,
                              venues: state.visibleMapVenues,
                              focus: state.originFocus,
                              viewport: state.mapViewport,
                              cameraFitNonce: state.cameraFitNonce,
                              showBackToOrigin: state.showBackToOrigin,
                              backToOriginLabel: state.backToOriginLabel,
                              onViewportChanged: cubit.onMapViewport,
                              onBackToOrigin: cubit.returnToOrigin,
                              onViewVenue: (venue) =>
                                  _openDetail(context, venue),
                            ),
                            if (_refreshing)
                              const Positioned(
                                top: ExploreChromeMetrics.mapOverlayTop,
                                left: 0,
                                right: 0,
                                child: LinearProgressIndicator(
                                  minHeight: 2,
                                  color: AppColors.primary,
                                  backgroundColor: AppColors.primarySoft,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    ValueListenableBuilder<double>(
                      valueListenable: _searchShrink,
                      builder: (context, shrink, _) {
                        return ExplorePinnedChrome(
                          shrinkOffset: state.pageTab == .map ? 0 : shrink,
                          search: state.search,
                          pageTab: state.pageTab,
                          filterCount: state.filter.activeCount,
                          grid: _grid,
                          onSearchTap: _openSearch,
                          onFilterTap: () => _openFilter(cubit),
                          onToggleLayout: () => setState(() => _grid = !_grid),
                          onPageTabChanged: (tab) => _onPageTab(cubit, tab),
                          onClearSearch: state.search.hasLocation
                              ? cubit.clearPlace
                              : null,
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Mounts the map on first Map-tab visit and keeps it offstage on Venues.
/// Camera resets to the origin fit when Map is opened again.
class _LazyMapPage extends StatefulWidget {
  const _LazyMapPage({
    required this.active,
    required this.status,
    required this.venues,
    required this.focus,
    required this.viewport,
    required this.cameraFitNonce,
    required this.showBackToOrigin,
    required this.backToOriginLabel,
    required this.onViewportChanged,
    required this.onBackToOrigin,
    required this.onViewVenue,
  });

  final bool active;
  final AppLoading status;
  final List<Venue> venues;
  final LatLng? focus;
  final MapViewport? viewport;
  final int cameraFitNonce;
  final bool showBackToOrigin;
  final String backToOriginLabel;
  final ValueChanged<MapViewport> onViewportChanged;
  final VoidCallback onBackToOrigin;
  final ValueChanged<Venue> onViewVenue;

  @override
  State<_LazyMapPage> createState() => _LazyMapPageState();
}

class _LazyMapPageState extends State<_LazyMapPage> {
  var _mountedOnce = false;

  @override
  void initState() {
    super.initState();
    _mountedOnce = widget.active;
  }

  @override
  void didUpdateWidget(covariant _LazyMapPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_mountedOnce) {
      _mountedOnce = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_mountedOnce) {
      return const ColoredBox(color: AppColors.background);
    }

    if ((widget.status == .loading || widget.status == .initial) &&
        widget.venues.isEmpty) {
      return const ColoredBox(
        color: AppColors.background,
        child: Center(child: Text('Loading venues…')),
      );
    }

    if (widget.status == .error && widget.venues.isEmpty) {
      return const ColoredBox(
        color: AppColors.background,
        child: Center(child: Text('Couldn’t load venues')),
      );
    }

    final mapped = [
      for (final v in widget.venues)
        if (v.hasCoordinates) v,
    ];

    if (mapped.isEmpty) {
      return const ColoredBox(
        color: AppColors.background,
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No arenas with a map pin yet. Open the list to pick an arena.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return IgnorePointer(
      ignoring: !widget.active,
      child: TickerMode(
        enabled: widget.active,
        child: Offstage(
          offstage: !widget.active,
          child: ExploreMapPanel(
            venues: mapped,
            focus: widget.focus,
            initialCenter: widget.viewport == null
                ? null
                : LatLng(
                    widget.viewport!.centerLat,
                    widget.viewport!.centerLng,
                  ),
            initialZoom: widget.viewport?.zoom,
            cameraFitNonce: widget.cameraFitNonce,
            onViewportChanged: widget.onViewportChanged,
            showBackToOrigin: widget.showBackToOrigin,
            backToOriginLabel: widget.backToOriginLabel,
            onBackToOrigin: widget.onBackToOrigin,
            onViewVenue: widget.onViewVenue,
            overlayTop: ExploreChromeMetrics.mapOverlayTop,
          ),
        ),
      ),
    );
  }
}

class _VenuesList extends StatelessWidget {
  const _VenuesList({
    required this.status,
    required this.errorMessage,
    required this.onRetry,
    required this.grid,
    required this.venues,
    required this.onSearchShrink,
    required this.onTap,
    required this.onRefresh,
    this.onBusy,
  });

  final AppLoading status;
  final String errorMessage;
  final Future<void> Function() onRetry;
  final bool grid;
  final List<Venue> venues;
  final ValueChanged<double> onSearchShrink;
  final ValueChanged<Venue> onTap;
  final Future<void> Function() onRefresh;
  final ValueChanged<bool>? onBusy;

  @override
  Widget build(BuildContext context) {
    final waiting = status.isLoading || status == AppLoading.initial;
    return TabRetapRefresh(
      tabIndex: AppBottomNav.exploreIndex,
      edgeOffset:
          ExploreChromeMetrics.searchBlock + ExploreChromeMetrics.tabsBlock,
      onRefresh: onRefresh,
      onBusy: onBusy,
      builder: (context, controller) {
        return ScrollHideBottomNav(
          child: CustomScrollView(
            controller: controller,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: ExploreChromeDelegate(onShrink: onSearchShrink),
              ),
              if (waiting && venues.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child:
                      (grid
                              ? const ExploreVenueGridShimmer()
                              : const ExploreVenueTileShimmerList())
                          .paddingSymmetric(horizontal: AppSizes.pagePadding),
                )
              else if (status.isError && venues.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: AppLoadingHandler(
                    status: status,
                    errorMessage: errorMessage,
                    onRetry: onRetry,
                    child: const SizedBox.shrink(),
                  ),
                )
              else if (venues.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.stadium_outlined,
                        size: 48,
                        color: AppColors.primary,
                      ),
                      12.h,
                      Text(
                        'No venues match',
                        textAlign: TextAlign.center,
                        style: context.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      6.h,
                      Text(
                        'Try another sport or clear filters.',
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.pagePadding,
                    4,
                    AppSizes.pagePadding,
                    110,
                  ),
                  sliver: grid
                      ? SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.64,
                              ),
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final venue = venues[index];
                            return ExploreVenueGridCard(
                              key: ValueKey(venue.id),
                              venue: venue,
                              onTap: () => onTap(venue),
                            );
                          }, childCount: venues.length),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final venue = venues[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: RepaintBoundary(
                                child: ExploreVenueTile(
                                  key: ValueKey(venue.id),
                                  venue: venue,
                                  onTap: () => onTap(venue),
                                ),
                              ),
                            );
                          }, childCount: venues.length),
                        ),
                ),
            ],
          ),
        );
      },
    );
  }
}
