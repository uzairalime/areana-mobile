import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/widgets/app_shimmer.dart';

class VenueReviewsPreviewShimmer extends StatelessWidget {
  const VenueReviewsPreviewShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        const ShimmerBox(width: 96, height: 18, radius: 8),
        12.h,
        const _ReviewBone(),
        10.h,
        const _ReviewBone(),
      ],
    ).shimmer();
  }
}

class VenueReviewsListShimmer extends StatelessWidget {
  const VenueReviewsListShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const .fromLTRB(20, 8, 20, 28),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const ShimmerBox(width: double.infinity, height: 88, radius: 18),
        12.h,
        const _ReviewBone(),
        12.h,
        const _ReviewBone(),
        12.h,
        const _ReviewBone(),
        12.h,
        const _ReviewBone(),
      ],
    ).shimmer();
  }
}

class SlotGridShimmer extends StatelessWidget {
  const SlotGridShimmer({super.key, this.count = 8});

  final int count;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        mainAxisExtent: 48,
      ),
      itemBuilder: (_, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.shimmerBase,
          borderRadius: BorderRadius.circular(AppSizes.radiusMd),
          border: Border.all(color: AppColors.outline),
        ),
      ),
    ).shimmer();
  }
}

class _ReviewBone extends StatelessWidget {
  const _ReviewBone();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              const ShimmerBox(width: 36, height: 36, radius: 18),
              10.w,
              Column(
                crossAxisAlignment: .start,
                children: [
                  const ShimmerBox(width: 110, height: 12, radius: 6),
                  6.h,
                  const ShimmerBox(width: 72, height: 10, radius: 5),
                ],
              ).expand(),
              const ShimmerBox(width: 48, height: 14, radius: 7),
            ],
          ),
          12.h,
          const ShimmerBox(width: double.infinity, height: 11, radius: 6),
          6.h,
          const ShimmerBox(width: 220, height: 11, radius: 6),
        ],
      ).paddingAll(14),
    );
  }
}

/// Body placeholder while the full venue detail is still loading.
class VenueDetailBodyShimmer extends StatelessWidget {
  const VenueDetailBodyShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        const ShimmerBox(width: 220, height: 28, radius: 8),
        12.h,
        const ShimmerBox(width: double.infinity, height: 14, radius: 6),
        8.h,
        const ShimmerBox(width: 260, height: 14, radius: 6),
        18.h,
        const ShimmerBox(width: double.infinity, height: 190, radius: 16),
        18.h,
        const VenueReviewsPreviewShimmer(),
      ],
    ).shimmer();
  }
}

class RelatedVenuesShimmer extends StatelessWidget {
  const RelatedVenuesShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        const ShimmerBox(width: 168, height: 18, radius: 8),
        12.h,
        SizedBox(
          height: 198,
          child: ListView.separated(
            scrollDirection: .horizontal,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 2,
            separatorBuilder: (_, _) => 12.w,
            itemBuilder: (_, _) => const _RelatedBone(),
          ),
        ),
      ],
    ).shimmer();
  }
}

/// Mirrors [_RelatedVenueCard]: photo, favorite disc, rating, name, location.
class _RelatedBone extends StatelessWidget {
  const _RelatedBone();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 168,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          const SizedBox(
            height: 112,
            width: 168,
            child: Stack(
              children: [
                ShimmerBox(width: 168, height: 112, radius: AppSizes.radiusMd),
                Positioned(
                  top: 8,
                  right: 8,
                  child: ShimmerBox(width: 32, height: 32, radius: 16),
                ),
              ],
            ),
          ),
          8.h,
          const Row(
            children: [
              ShimmerBox(width: 14, height: 14, radius: 7),
              SizedBox(width: 4),
              ShimmerBox(width: 24, height: 12, radius: 6),
            ],
          ),
          4.h,
          const ShimmerBox(width: 120, height: 13, radius: 6),
          4.h,
          const Row(
            children: [
              ShimmerBox(width: 13, height: 13, radius: 6),
              SizedBox(width: 2),
              ShimmerBox(width: 108, height: 11, radius: 5),
            ],
          ),
        ],
      ),
    );
  }
}
