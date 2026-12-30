import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/media_slider/muted_loop_video.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/rating_star.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../model/venue.dart';
import 'venue_offer_badge.dart';

class VenueCard extends StatelessWidget {
  const VenueCard({
    super.key,
    required this.venue,
    required this.onOpen,
    this.isFavorite = false,
    this.onFavoriteTap,
    this.showFavorite = true,
  });

  final Venue venue;
  final VoidCallback onOpen;
  final bool isFavorite;
  final VoidCallback? onFavoriteTap;

  /// When true, shows the heart on the photo (requires [onFavoriteTap]).
  final bool showFavorite;

  static const double height = 248;

  @override
  Widget build(BuildContext context) {
    final favoriteTap = showFavorite ? onFavoriteTap : null;
    return Material(
      color: AppColors.primary,
      borderRadius: BorderRadius.circular(AppSizes.radiusXl),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusXl),
            boxShadow: AppTheme.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.radiusXl),
            child: SizedBox(
              height: height,
              width: double.infinity,
              child: Hero(
                tag: 'venue-hero-${venue.id}',
                child: Stack(
                  fit: .expand,
                  children: [
                    VenueCover(
                      imageUrl: venue.coverUrl,
                      videoUrl: venue.videoUrl,
                      height: height,
                      width: double.infinity,
                      memCacheWidth: 800,
                      fallback: CourtHeroCanvas(
                        color: venue.heroColor,
                        height: height,
                        showGradient: false,
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: .topCenter,
                          end: .bottomCenter,
                          colors: [
                            Color(0x730D1B14),
                            Color(0x000D1B14),
                            Color(0x140D1B14),
                            Color(0xE60D1B14),
                          ],
                          stops: [0, 0.28, 0.48, 1],
                        ),
                      ),
                    ),
                    if (venue.hasOffer)
                      Positioned(
                        top: 12,
                        left: 12,
                        right: favoriteTap != null ? 56 : 12,
                        child: Align(
                          alignment: .centerLeft,
                          child: VenueOfferBadge(label: venue.offerBadge),
                        ),
                      ),
                    if (favoriteTap != null)
                      Positioned(
                        top: 12,
                        right: 12,
                        child: _FavoriteButton(
                          isFavorite: isFavorite,
                          onTap: favoriteTap,
                        ),
                      ),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 14,
                      child: _VenueOverlay(venue: venue),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VenueOverlay extends StatelessWidget {
  const _VenueOverlay({required this.venue});

  final Venue venue;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(
          venue.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.textTheme.titleMedium?.copyWith(
            color: AppColors.surface,
            fontWeight: .w800,
            letterSpacing: -0.2,
          ),
        ),
        4.h,
        Row(
          children: [
            const Icon(
              Icons.location_on_outlined,
              size: 15,
              color: Color(0xE6FFFFFF),
            ),
            4.w,
            Text(
              venue.location,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.bodySmall?.copyWith(
                color: const Color(0xE6FFFFFF),
                fontSize: 13,
              ),
            ).expand(),
            if (venue.hasRating) ...[
              8.w,
              const RatingStar(size: 16),
              2.w,
              Text(
                venue.rating.toStringAsFixed(1),
                style: context.textTheme.labelLarge?.copyWith(
                  color: AppColors.surface,
                  fontWeight: .w800,
                ),
              ),
            ],
          ],
        ),
        if (venue.priceFrom > 0) ...[
          8.h,
          Row(
            children: [
              Text(
                '${MoneyFormat.pkr(venue.priceFrom)}/hr',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.titleSmall?.copyWith(
                  color: AppColors.accent,
                  fontWeight: .w800,
                ),
              ),
              if (venue.hasDiscountedPrice) ...[
                8.w,
                Text(
                  MoneyFormat.pkr(venue.originalPriceFrom),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: const Color(0x9EFFFFFF),
                    fontWeight: .w600,
                    decoration: TextDecoration.lineThrough,
                    decorationColor: const Color(0x9EFFFFFF),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({required this.isFavorite, required this.onTap});

  final bool isFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.96),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: 18,
            color: isFavorite ? AppColors.error : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
