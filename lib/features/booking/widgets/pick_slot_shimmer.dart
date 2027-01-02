import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/custom_image_carousel.dart';
import '../../../core/widgets/app_shimmer.dart';

/// Skeleton that mirrors [PickSlotScreen] (hero → sheet sections → sticky CTA).
class PickSlotShimmer extends StatelessWidget {
  const PickSlotShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Column(
        children: [
          Expanded(
            child: CustomScrollView(
              physics: const NeverScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Stack(
                    children: [
                      ShimmerBox(
                        width: double.infinity,
                        height: venueCarouselHeight(context),
                        radius: 0,
                      ).shimmer(),
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const .all(16),
                          child: Row(
                            children: [
                              const _HeaderCircle(),
                              const Spacer(),
                              const _HeaderCircle(),
                              8.w,
                              const _HeaderCircle(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: const .fromLTRB(
                    AppSizes.pagePadding,
                    18,
                    AppSizes.pagePadding,
                    28,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Row(
                          children: [
                            const ShimmerBox(
                              width: 96,
                              height: 32,
                              radius: AppSizes.radiusPill,
                            ),
                            8.w,
                            const ShimmerBox(
                              width: 104,
                              height: 32,
                              radius: AppSizes.radiusPill,
                            ),
                          ],
                        ),
                        12.h,
                        const ShimmerBox(width: 240, height: 28, radius: 10),
                        AppSizes.spaceLg.h,
                        const ShimmerBox(width: 118, height: 17, radius: 8),
                        10.h,
                        const Row(
                          children: [
                            ShimmerBox(
                              width: 168,
                              height: 52,
                              radius: AppSizes.radiusLg,
                            ),
                            SizedBox(width: 8),
                            ShimmerBox(
                              width: 168,
                              height: 52,
                              radius: AppSizes.radiusLg,
                            ),
                          ],
                        ),
                        AppSizes.spaceLg.h,
                        // Pick a date + custom date
                        Row(
                          children: [
                            const ShimmerBox(width: 108, height: 17, radius: 8),
                            const Spacer(),
                            const ShimmerBox(
                              width: 92,
                              height: 32,
                              radius: AppSizes.radiusPill,
                            ),
                          ],
                        ),
                        10.h,
                        const SizedBox(
                          height: 76,
                          child: Row(
                            children: [
                              _TileBone(
                                width: 68,
                                height: 76,
                                radius: AppSizes.radiusLg,
                              ),
                              SizedBox(width: 8),
                              _TileBone(
                                width: 68,
                                height: 76,
                                radius: AppSizes.radiusLg,
                              ),
                              SizedBox(width: 8),
                              _TileBone(
                                width: 68,
                                height: 76,
                                radius: AppSizes.radiusLg,
                              ),
                              SizedBox(width: 8),
                              _TileBone(
                                width: 68,
                                height: 76,
                                radius: AppSizes.radiusLg,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: _TileBone(
                                  height: 76,
                                  radius: AppSizes.radiusLg,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AppSizes.spaceLg.h,
                        // Available slots header + legend
                        Row(
                          children: [
                            const ShimmerBox(
                              width: 132,
                              height: 17,
                              radius: 8,
                            ).expand(),
                            const ShimmerBox(width: 36, height: 10, radius: 5),
                            8.w,
                            const ShimmerBox(width: 36, height: 10, radius: 5),
                            8.w,
                            const ShimmerBox(width: 44, height: 10, radius: 5),
                          ],
                        ),
                        10.h,
                        GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.7,
                          children: const [
                            _TileBone(),
                            _TileBone(),
                            _TileBone(),
                            _TileBone(),
                            _TileBone(),
                            _TileBone(),
                          ],
                        ),
                      ],
                    ).shimmer(),
                  ),
                ),
              ],
            ),
          ),
          // Matches the label-only [BookingStickyBar] button.
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppSizes.radiusSm),
            ),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.outline)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const .fromLTRB(
                    AppSizes.pagePadding,
                    12,
                    AppSizes.pagePadding,
                    18,
                  ),
                  child: const ShimmerBox(
                    width: double.infinity,
                    height: AppSizes.buttonHeight,
                    radius: AppSizes.radiusPill,
                  ).shimmer(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCircle extends StatelessWidget {
  const _HeaderCircle();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        shape: .circle,
      ),
      child: const SizedBox(width: 44, height: 44),
    );
  }
}

class _TileBone extends StatelessWidget {
  const _TileBone({this.width, this.height, this.radius = AppSizes.radiusMd});

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.shimmerBase,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
