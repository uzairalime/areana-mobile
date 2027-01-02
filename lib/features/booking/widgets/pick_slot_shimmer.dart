import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/widgets/app_shimmer.dart';

/// Skeleton that mirrors [PickSlotScreen] (step header → sections → sticky CTA).
class PickSlotShimmer extends StatelessWidget {
  const PickSlotShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Column(
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.background,
              border: Border(bottom: BorderSide(color: AppColors.outline)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const .fromLTRB(8, 4, AppSizes.pagePadding, 10),
                child: Column(
                  children: [
                    const SizedBox(
                      height: 56,
                      child: Row(
                        children: [
                          ShimmerBox(width: 36, height: 36, radius: 18),
                          Spacer(),
                          ShimmerBox(width: 148, height: 18, radius: 8),
                          Spacer(),
                          SizedBox(width: 36),
                        ],
                      ),
                    ),
                    8.h,
                    const ShimmerBox(
                      width: double.infinity,
                      height: 4,
                      radius: AppSizes.radiusPill,
                    ),
                  ],
                ),
              ),
            ),
          ).shimmer(),
          Expanded(
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const .fromLTRB(
                AppSizes.pagePadding,
                12,
                AppSizes.pagePadding,
                28,
              ),
              children: [
                const ShimmerBox(width: 220, height: 18, radius: 8),
                10.h,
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
                        child: _TileBone(height: 76, radius: AppSizes.radiusLg),
                      ),
                    ],
                  ),
                ),
                AppSizes.spaceLg.h,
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
