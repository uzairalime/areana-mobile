import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/widgets/app_custom_app_bar.dart';
import 'home_search_bar.dart';

/// Greeting scrolls away. The search stays under the status bar and
/// picks up a shadow as it pins.
class HomeChromeDelegate extends SliverPersistentHeaderDelegate {
  HomeChromeDelegate({
    required this.topInset,
    required this.onAvatarTap,
    required this.onMessages,
    required this.onNotifications,
    required this.onSearchTap,
    required this.onFilter,
    this.filterCount = 0,
  });

  final double topInset;
  final VoidCallback onAvatarTap;
  final VoidCallback onMessages;
  final VoidCallback onNotifications;
  final VoidCallback onSearchTap;
  final VoidCallback onFilter;
  final int filterCount;

  static const double _searchPad = 8;

  /// Full chrome height, including the status bar, used to place the
  /// refresh spinner just under the search field.
  static double expandedExtent(double topInset) =>
      topInset + AppCustomAppBar.toolbarHeight + AppSizes.searchHeight + _searchPad * 2;

  double get _searchBlock => AppSizes.searchHeight + _searchPad * 2;

  @override
  double get minExtent => topInset + _searchBlock;

  @override
  double get maxExtent => topInset + AppCustomAppBar.toolbarHeight + _searchBlock;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = maxExtent - minExtent;
    final t = range <= 0 ? 1.0 : (shrinkOffset / range).clamp(0.0, 1.0);
    final shown = 1 - Curves.easeOutCubic.transform(t);
    return RepaintBoundary(
      child: ColoredBox(
        color: AppColors.background,
        child: Column(
          children: [
            SizedBox(height: topInset),
            ClipRect(
              child: Align(
                alignment: Alignment.bottomCenter,
                heightFactor: shown,
                child: SizedBox(
                  height: AppCustomAppBar.toolbarHeight,
                  child: AppCustomAppBar(
                    includeSafeArea: false,
                    onAvatarTap: onAvatarTap,
                    onMessages: onMessages,
                    onNotifications: onNotifications,
                  ),
                ),
              ),
            ),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.background,
                  boxShadow: t == 0
                      ? null
                      : [
                          BoxShadow(
                            color: const Color(0xFF0D1B14).withValues(alpha: 0.08 * t),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                  border: Border(
                    bottom: BorderSide(
                      color: AppColors.outline.withValues(alpha: t),
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.pagePadding,
                    _searchPad,
                    AppSizes.pagePadding,
                    _searchPad,
                  ),
                  child: HomeSearchBar(
                    onSearchTap: onSearchTap,
                    onFilter: onFilter,
                    filterCount: filterCount,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant HomeChromeDelegate oldDelegate) {
    return oldDelegate.topInset != topInset ||
        oldDelegate.onAvatarTap != onAvatarTap ||
        oldDelegate.onMessages != onMessages ||
        oldDelegate.onNotifications != onNotifications ||
        oldDelegate.onSearchTap != onSearchTap ||
        oldDelegate.onFilter != onFilter ||
        oldDelegate.filterCount != filterCount;
  }
}
