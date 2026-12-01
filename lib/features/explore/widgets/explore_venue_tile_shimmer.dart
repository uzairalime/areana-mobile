import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_shimmer.dart';

/// Tall explore-card shimmer. The photo bone is half the screen.
class ExploreVenueTileShimmerList extends StatelessWidget {
  const ExploreVenueTileShimmerList({super.key, this.count = 2});

  final int count;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const .fromLTRB(0, 4, 0, 110),
      itemCount: count,
      separatorBuilder: (_, _) => 12.h,
      itemBuilder: (_, _) => const ExploreVenueTileShimmer(),
    ).shimmer();
  }
}

class ExploreVenueTileShimmer extends StatelessWidget {
  const ExploreVenueTileShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final imageHeight = MediaQuery.sizeOf(context).height * 0.5;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppTheme.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            SizedBox(
              height: imageHeight,
              child: const Stack(
                fit: .expand,
                children: [
                  ShimmerBox(
                    width: double.infinity,
                    height: double.infinity,
                    radius: 0,
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: ShimmerBox(width: 72, height: 24, radius: 999),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: ShimmerBox(width: 32, height: 32, radius: 16),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: .fromLTRB(14, 12, 14, 12),
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  ShimmerBox(width: 48, height: 12, radius: 6),
                  SizedBox(height: 8),
                  ShimmerBox(width: 180, height: 16, radius: 8),
                  SizedBox(height: 8),
                  ShimmerBox(width: 140, height: 12, radius: 6),
                  SizedBox(height: 8),
                  ShimmerBox(width: 88, height: 16, radius: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ExploreVenueGridShimmer extends StatelessWidget {
  const ExploreVenueGridShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const .fromLTRB(0, 4, 0, 110),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.64,
      ),
      itemCount: 4,
      itemBuilder: (_, _) => const DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.all(Radius.circular(16)),
        ),
        child: SizedBox.expand(),
      ),
    ).shimmer();
  }
}
