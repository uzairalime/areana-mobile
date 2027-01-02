import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_shimmer.dart';
import 'shop_list_card.dart';

class ShopListCardShimmerList extends StatelessWidget {
  const ShopListCardShimmerList({super.key, this.count = 6});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          const ShopListCardShimmer(),
          if (i < count - 1) AppSizes.spaceMd.h,
        ],
      ],
    ).shimmer();
  }
}

class ShopListCardShimmer extends StatelessWidget {
  const ShopListCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const ShimmerBox(
              width: ShopListCard.coverSize,
              height: ShopListCard.coverSize,
              radius: AppSizes.radiusMd,
            ),
            12.w,
            Column(
              crossAxisAlignment: .start,
              children: [
                const ShimmerBox(width: 160, height: 14, radius: 7),
                10.h,
                const ShimmerBox(width: 96, height: 12, radius: 6),
              ],
            ).expand(),
            const ShimmerBox(width: 32, height: 32, radius: 16),
          ],
        ),
      ),
    );
  }
}
