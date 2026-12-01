import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/muted_loop_video.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/rating_star.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../../home/model/venue.dart';
import '../../home/widgets/sport_type_badge.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/cubit/profile_state.dart';
import '../../profile/venue_favorite.dart';

/// Full-width explore card. The photo is half the screen; details sit under it.
class ExploreVenueTile extends StatelessWidget {
  const ExploreVenueTile({super.key, required this.venue, required this.onTap});

  final Venue venue;
  final VoidCallback onTap;

  /// Rating, title, location, and price, including the card padding.
  static const factsHeight = 120.0;

  @override
  Widget build(BuildContext context) {
    final imageHeight = MediaQuery.sizeOf(context).height * 0.5;
    final cacheWidth =
        (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(480, 1400);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.radiusXl),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusXl),
          side: const BorderSide(color: AppColors.outline),
        ),
        clipBehavior: .antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              SizedBox(
                height: imageHeight,
                child: Stack(
                  fit: .expand,
                  children: [
                    VenueCover(
                      imageUrl: venue.coverUrl,
                      videoUrl: venue.videoUrl,
                      width: double.infinity,
                      height: imageHeight,
                      memCacheWidth: cacheWidth,
                      fallback: CourtHeroCanvas(
                        color: venue.heroColor,
                        height: imageHeight,
                        showGradient: false,
                      ),
                    ),
                    if (venue.sport.trim().isNotEmpty)
                      Positioned(
                        left: 12,
                        top: 12,
                        right: 56,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: SportTypeBadge(
                            sport: venue.sport,
                            fontSize: 12,
                            iconSize: 14,
                            horizontal: 10,
                            vertical: 5,
                          ),
                        ),
                      ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: _ExploreFavorite(venueId: venue.id),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: factsHeight,
                child: Padding(
                  padding: const .fromLTRB(14, 12, 14, 12),
                  child: _VenueFacts(venue: venue, titleSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two-up explore card: photo, favorite, then the same facts as the list.
class ExploreVenueGridCard extends StatelessWidget {
  const ExploreVenueGridCard({
    super.key,
    required this.venue,
    required this.onTap,
  });

  final Venue venue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.outline),
        ),
        clipBehavior: .antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: .start,
            children: [
              Expanded(
                child: Stack(
                  fit: .expand,
                  children: [
                    VenueCover(
                      imageUrl: venue.coverUrl,
                      videoUrl: venue.videoUrl,
                      width: double.infinity,
                      height: double.infinity,
                      memCacheWidth: 500,
                      fallback: CourtHeroCanvas(
                        color: venue.heroColor,
                        height: 140,
                        showGradient: false,
                      ),
                    ),
                    if (venue.sport.trim().isNotEmpty)
                      Positioned(
                        left: 8,
                        top: 8,
                        right: 8,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: SportTypeBadge(
                            sport: venue.sport,
                            fontSize: 11,
                            iconSize: 13,
                            horizontal: 8,
                            vertical: 4,
                          ),
                        ),
                      ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: _ExploreFavorite(venueId: venue.id),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const .fromLTRB(10, 8, 10, 10),
                child: _VenueFacts(venue: venue, titleSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VenueFacts extends StatelessWidget {
  const _VenueFacts({required this.venue, required this.titleSize});

  final Venue venue;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        if (venue.hasRating) ...[
          Row(
            children: [
              const RatingStar(size: 13),
              4.w,
              Text(
                venue.rating.toStringAsFixed(1),
                style: context.textTheme.labelMedium?.copyWith(
                  fontWeight: .w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          4.h,
        ],
        Text(
          venue.name,
          maxLines: 1,
          overflow: .ellipsis,
          style: context.textTheme.titleSmall?.copyWith(
            fontWeight: .w800,
            fontSize: titleSize,
            height: 1.2,
          ),
        ),
        4.h,
        Row(
          children: [
            const Icon(
              Icons.location_on_rounded,
              size: 13,
              color: AppColors.textSecondary,
            ),
            2.w,
            Text(
              venue.location,
              maxLines: 1,
              overflow: .ellipsis,
              style: context.textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ).expand(),
          ],
        ),
        6.h,
        Row(
          children: [
            Text(
              MoneyFormat.pkr(venue.priceFrom),
              style: context.textTheme.titleSmall?.copyWith(
                fontWeight: .w800,
                fontSize: titleSize,
              ),
            ),
            4.w,
            Text(
              '/hr',
              style: context.textTheme.labelSmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ExploreFavorite extends StatelessWidget {
  const _ExploreFavorite({required this.venueId});

  final String venueId;

  @override
  Widget build(BuildContext context) {
    ProfileCubit? profile;
    try {
      profile = BlocProvider.of<ProfileCubit>(context);
    } on FlutterError {
      profile = null;
    }
    if (profile == null) {
      return const _FavoriteDisc(saved: false);
    }
    return BlocBuilder<ProfileCubit, ProfileState>(
      bloc: profile,
      buildWhen: (previous, current) =>
          previous.isVenueSaved(venueId) != current.isVenueSaved(venueId) ||
          previous.isFavoriteBusy(venueId) != current.isFavoriteBusy(venueId),
      builder: (context, state) {
        final busy = state.isFavoriteBusy(venueId);
        return _FavoriteDisc(
          saved: state.isVenueSaved(venueId),
          onTap: busy ? null : () => onVenueFavoriteTap(context, venueId),
        );
      },
    );
  }
}

class _FavoriteDisc extends StatelessWidget {
  const _FavoriteDisc({required this.saved, this.onTap});

  final bool saved;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.96),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap == null
            ? null
            : () {
                AppHaptics.selection();
                onTap!();
              },
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: 16,
            color: saved ? AppColors.error : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
