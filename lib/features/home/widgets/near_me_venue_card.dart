import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/muted_loop_video.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/rating_star.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/cubit/profile_state.dart';
import '../../profile/venue_favorite.dart';
import '../model/nearby_venue.dart';

/// Same strip card as Recommended venues on the detail page.
class NearMeVenueCard extends StatelessWidget {
  const NearMeVenueCard({super.key, required this.item, required this.onTap});

  final NearbyVenue item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final venue = item.venue;
    return SizedBox(
      width: 168,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 112,
              width: double.infinity,
              child: Stack(
                fit: .expand,
                children: [
                  VenueCover(
                    imageUrl: venue.coverUrl,
                    videoUrl: venue.videoUrl,
                    height: 112,
                    width: 168,
                    memCacheWidth: 400,
                    fallback: CourtHeroCanvas(
                      color: venue.heroColor,
                      height: 112,
                      showGradient: false,
                    ),
                  ).onTap(() {
                    AppHaptics.selection();
                    onTap();
                  }),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: _NearFavoriteButton(venueId: venue.id),
                  ),
                ],
              ),
            ),
          ),
          8.h,
          GestureDetector(
            behavior: .opaque,
            onTap: () {
              AppHaptics.selection();
              onTap();
            },
            child: Column(
              crossAxisAlignment: .start,
              children: [
                if (venue.hasRating) ...[
                  Row(
                    children: [
                      const RatingStar(size: 14),
                      4.w,
                      Text(
                        venue.rating.toStringAsFixed(1),
                        style: context.textTheme.labelLarge?.copyWith(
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
                    fontSize: 13,
                  ),
                ),
                if (venue.location.isNotEmpty) ...[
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
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NearFavoriteButton extends StatelessWidget {
  const _NearFavoriteButton({required this.venueId});

  final String venueId;

  @override
  Widget build(BuildContext context) {
    final profile = _maybeProfile(context);
    if (profile == null) {
      return _FavoriteDisc(saved: false, onTap: () {});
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

ProfileCubit? _maybeProfile(BuildContext context) {
  try {
    return BlocProvider.of<ProfileCubit>(context);
  } on FlutterError {
    return null;
  }
}

class _FavoriteDisc extends StatelessWidget {
  const _FavoriteDisc({required this.saved, required this.onTap});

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
