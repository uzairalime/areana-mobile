import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/cache_image.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_haptics.dart';
import '../model/shop_models.dart';

/// Directory row for one public shop. Cover comes from the list API.
class ShopListCard extends StatelessWidget {
  const ShopListCard({super.key, required this.shop, required this.onOpen});

  final ShopCard shop;
  final VoidCallback onOpen;

  static const double coverSize = 96;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.radiusXl);
    return Material(
      color: AppColors.surface,
      borderRadius: radius,
      child: InkWell(
        onTap: () {
          AppHaptics.selection();
          onOpen();
        },
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: AppColors.outline),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _ShopCover(url: shop.cover),
                12.w,
                Column(
                  crossAxisAlignment: .start,
                  mainAxisAlignment: .center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      shop.name,
                      maxLines: 2,
                      overflow: .ellipsis,
                      style: context.textTheme.titleSmall?.copyWith(
                        fontWeight: .w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                    6.h,
                    Text(
                      'Sports shop',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: .w700,
                      ),
                    ),
                    if (shop.city.trim().isNotEmpty) ...[
                      6.h,
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: AppColors.textSecondary,
                          ),
                          4.w,
                          Text(
                            shop.city,
                            maxLines: 1,
                            overflow: .ellipsis,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ).expand(),
                        ],
                      ),
                    ],
                  ],
                ).expand(),
                8.w,
                const _OpenDisc(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShopCover extends StatelessWidget {
  const _ShopCover({required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    const size = ShopListCard.coverSize;
    final radius = BorderRadius.circular(AppSizes.radiusMd);
    final fallback = const ColoredBox(
      color: AppColors.primarySoft,
      child: Center(
        child: Icon(
          Icons.storefront_rounded,
          color: AppColors.primary,
          size: 32,
        ),
      ),
    );
    final cover = url?.trim() ?? '';
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        width: size,
        height: size,
        child: cover.isEmpty
            ? fallback
            : CacheImage(
                url: cover,
                width: size,
                height: size,
                memCacheWidth: 240,
                errorWidget: fallback,
              ),
      ),
    );
  }
}

class _OpenDisc extends StatelessWidget {
  const _OpenDisc();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.accent,
        shape: BoxShape.circle,
      ),
      child: SizedBox(
        width: 32,
        height: 32,
        child: Icon(
          Icons.arrow_forward_rounded,
          size: 16,
          color: AppColors.onAccent,
        ),
      ),
    );
  }
}

/// Home entry into the sports shop catalog.
class SportsShopEntryCard extends StatelessWidget {
  const SportsShopEntryCard({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.radiusXl);
    return Material(
      color: AppColors.primary,
      borderRadius: radius,
      child: InkWell(
        onTap: () {
          AppHaptics.selection();
          onOpen();
        },
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: AppTheme.cardShadow,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(AppSizes.radiusSm),
                  ),
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(
                      Icons.shopping_bag_rounded,
                      color: AppColors.onAccent,
                      size: 24,
                    ),
                  ),
                ),
                12.w,
                Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Sports shop',
                      style: context.textTheme.titleSmall?.copyWith(
                        color: AppColors.onPrimary,
                        fontWeight: .w800,
                      ),
                    ),
                    4.h,
                    Text(
                      'Gear from local shops. You pay the shop.',
                      maxLines: 2,
                      overflow: .ellipsis,
                      style: context.textTheme.bodySmall?.copyWith(
                        color: AppColors.accentSoft,
                      ),
                    ),
                  ],
                ).expand(),
                8.w,
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.accent,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
