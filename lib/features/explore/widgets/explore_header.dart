import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/filter_icon_button.dart';
import '../../../core/widgets/labels_builder.dart';
import '../model/explore_models.dart';

class ExploreSearchRow extends StatelessWidget {
  const ExploreSearchRow({
    super.key,
    required this.search,
    required this.onSearchTap,
    required this.onFilterTap,
    this.onToggleLayout,
    this.grid = false,
    this.onClearSearch,
    this.filterCount = 0,
  });

  final ExploreSearchCriteria search;
  final VoidCallback onSearchTap;
  final VoidCallback onFilterTap;
  final VoidCallback? onToggleLayout;
  final bool grid;
  final VoidCallback? onClearSearch;
  final int filterCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                border: Border.all(color: AppColors.outline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onSearchTap,
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      child: Padding(
                        padding: const .fromLTRB(14, 12, 8, 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.search_rounded,
                              size: 18,
                              color: AppColors.textSecondary,
                            ),
                            8.w,
                            Text(
                              search.hasLocation
                                  ? search.pillSummary
                                  : 'Search city, area or arena',
                              maxLines: 1,
                              overflow: .ellipsis,
                              style: context.textTheme.labelLarge?.copyWith(
                                fontWeight: search.hasLocation ? .w700 : .w500,
                                fontSize: 13,
                                color: search.hasLocation
                                    ? AppColors.text
                                    : AppColors.textSecondary,
                              ),
                            ).expand(),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (search.hasLocation && onClearSearch != null)
                    IconButton(
                      onPressed: onClearSearch,
                      tooltip: 'Clear search',
                      visualDensity: .compact,
                      padding: const .only(right: 6),
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (onToggleLayout != null) ...[
          8.w,
          _LayoutToggle(grid: grid, onTap: onToggleLayout!),
        ],
        8.w,
        FilterIconButton(
          onTap: onFilterTap,
          count: filterCount,
          size: 44,
          circular: true,
        ),
      ],
    );
  }
}

/// Fixed heights for the collapsing explore header. Search closes;
/// Venues/Map stays pinned.
abstract final class ExploreChromeMetrics {
  static const searchRow = 48.0;
  static const searchTop = 10.0;
  static const searchGap = 12.0;
  static const tabs = 52.0;
  static const tabsBottom = 10.0;

  static const searchBlock = searchTop + searchRow + searchGap;
  static const tabsBlock = tabs + tabsBottom;

  /// Map controls start just under the floating search and tabs.
  static const mapOverlayTop = searchBlock + tabsBlock + 8;
}

/// One Venues/Map control for both pages, so the pill can slide like Bookings.
///
/// The list keeps an empty sliver of the same height. This paints the search
/// and the tabs on top, and it stays mounted when the page changes.
class ExplorePinnedChrome extends StatelessWidget {
  const ExplorePinnedChrome({
    super.key,
    required this.shrinkOffset,
    required this.search,
    required this.pageTab,
    required this.onSearchTap,
    required this.onFilterTap,
    required this.onPageTabChanged,
    this.onToggleLayout,
    this.grid = false,
    this.onClearSearch,
    this.filterCount = 0,
  });

  /// How far the search has closed. `0` is fully open.
  final double shrinkOffset;
  final ExploreSearchCriteria search;
  final ExplorePageTab pageTab;
  final VoidCallback onSearchTap;
  final VoidCallback onFilterTap;
  final ValueChanged<ExplorePageTab> onPageTabChanged;
  final VoidCallback? onToggleLayout;
  final bool grid;
  final VoidCallback? onClearSearch;
  final int filterCount;

  @override
  Widget build(BuildContext context) {
    final range = ExploreChromeMetrics.searchBlock;
    final t = range <= 0 ? 1.0 : (shrinkOffset / range).clamp(0.0, 1.0);
    final shown = 1 - Curves.easeOutCubic.transform(t);
    final height =
        ExploreChromeMetrics.searchBlock +
        ExploreChromeMetrics.tabsBlock -
        shrinkOffset.clamp(0.0, range);
    final chrome = Column(
      children: [
        ClipRect(
          key: const Key('explore-search-clip'),
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: shown,
            child: SizedBox(
              height: ExploreChromeMetrics.searchBlock,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding,
                  ExploreChromeMetrics.searchTop,
                  AppSizes.pagePadding,
                  ExploreChromeMetrics.searchGap,
                ),
                child: ExploreSearchRow(
                  search: search,
                  filterCount: filterCount,
                  grid: grid,
                  onSearchTap: onSearchTap,
                  onFilterTap: onFilterTap,
                  onToggleLayout: pageTab == .venues ? onToggleLayout : null,
                  onClearSearch: onClearSearch,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: AppColors.outline.withValues(alpha: t),
                ),
              ),
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.pagePadding,
                  0,
                  AppSizes.pagePadding,
                  ExploreChromeMetrics.tabsBottom,
                ),
                child: SizedBox(
                  height: ExploreChromeMetrics.tabs,
                  child: BuildLabels<ExplorePageTab>(
                    key: const ValueKey('explore-page-tabs'),
                    expanded: true,
                    labels: ExplorePageTab.values,
                    label: pageTab,
                    textOf: (value) => value.label,
                    itemHorizontalPadding: 18,
                    onChange: onPageTabChanged,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    return SizedBox(
      height: height,
      child: ColoredBox(
        color: pageTab == .map ? Colors.transparent : AppColors.background,
        child: chrome,
      ),
    );
  }
}

/// Empty pinned space that matches [ExplorePinnedChrome]. Reports how far
/// the search has closed so the one tab bar above the pages can follow.
class ExploreChromeDelegate extends SliverPersistentHeaderDelegate {
  ExploreChromeDelegate({required this.onShrink});

  final ValueChanged<double> onShrink;

  @override
  double get minExtent => ExploreChromeMetrics.tabsBlock;

  @override
  double get maxExtent =>
      ExploreChromeMetrics.searchBlock + ExploreChromeMetrics.tabsBlock;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final offset = shrinkOffset.clamp(0.0, ExploreChromeMetrics.searchBlock);
    WidgetsBinding.instance.addPostFrameCallback((_) => onShrink(offset));
    return const SizedBox.expand(
      child: ColoredBox(color: AppColors.background),
    );
  }

  @override
  bool shouldRebuild(covariant ExploreChromeDelegate oldDelegate) => true;
}

class _LayoutToggle extends StatelessWidget {
  const _LayoutToggle({required this.grid, required this.onTap});

  final bool grid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: grid ? 'Show list' : 'Show grid',
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(side: BorderSide(color: AppColors.outline)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            AppHaptics.selection();
            onTap();
          },
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              grid ? Icons.view_list_rounded : Icons.grid_view_rounded,
              size: 20,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}
