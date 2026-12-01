import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/cache_image.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/session_cubit.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/venue_navigation.dart';
import '../../../core/widgets/rating_star.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/cubit/profile_state.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../../profile/model/legal_doc.dart';
import '../model/areana_models.dart';
import '../model/venue.dart';

const kVenueReviewPreviewCount = 4;

/// Courts + reviews sections for the venue detail screen.
/// Courts are informational; booking stays on the page action.
class VenueCourtsSection extends StatelessWidget {
  const VenueCourtsSection({super.key, required this.detail});

  final AreanaVenueDetail detail;

  @override
  Widget build(BuildContext context) {
    final venue = detail.venue.toVenue();
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          'Courts',
          style: context.textTheme.titleMedium?.copyWith(fontWeight: .w800),
        ),
        10.h,
        if (detail.courts.isEmpty)
          Text(
            'No courts listed for this arena yet.',
            style: context.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          )
        else
          for (final court in detail.courts) ...[
            _CourtRow(court: court, venue: venue),
            8.h,
          ],
      ],
    );
  }
}

class _CourtRow extends StatelessWidget {
  const _CourtRow({required this.court, required this.venue});

  final AreanaCourt court;
  final Venue venue;

  String get _thumbUrl {
    for (final url in court.images) {
      if (url.trim().isNotEmpty) return url.trim();
    }
    return venue.coverUrl;
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.outline),
      ),
      child: Padding(
        padding: const .all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 56,
                height: 56,
                child: CacheImage(
                  url: _thumbUrl,
                  width: 56,
                  height: 56,
                  memCacheWidth: 160,
                  errorWidget: CourtHeroCanvas(
                    color: venue.heroColor,
                    height: 56,
                    showGradient: false,
                  ),
                ),
              ),
            ),
            12.w,
            Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  court.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.titleSmall?.copyWith(
                    fontWeight: .w800,
                    fontSize: 15,
                  ),
                ),
                if (court.specLine.trim().isNotEmpty) ...[
                  2.h,
                  Text(
                    court.specLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                4.h,
                Text(
                  '${MoneyFormat.pkr(court.pricePerHour)}/hr',
                  style: context.textTheme.labelLarge?.copyWith(
                    fontWeight: .w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ).expand(),
          ],
        ),
      ),
    );
  }
}

class VenueReviewsSection extends StatelessWidget {
  const VenueReviewsSection({
    super.key,
    required this.reviews,
    required this.hasMore,
    required this.reviewCount,
    this.onSeeMore,
  });

  final List<AreanaReview> reviews;
  final bool hasMore;
  final int reviewCount;
  final VoidCallback? onSeeMore;

  @override
  Widget build(BuildContext context) {
    final preview = reviews.take(kVenueReviewPreviewCount).toList();
    final showSeeMore =
        onSeeMore != null &&
        (reviewCount > 0 ||
            preview.isNotEmpty ||
            hasMore ||
            reviews.length > kVenueReviewPreviewCount);
    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Text(
              'Reviews',
              style: context.textTheme.titleMedium?.copyWith(fontWeight: .w800),
            ).expand(),
            if (showSeeMore)
              _ViewAllButton(onPressed: onSeeMore!)
            else if (reviewCount > 0)
              Text(
                '$reviewCount',
                style: context.textTheme.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: .w700,
                ),
              ),
          ],
        ),
        10.h,
        if (preview.isEmpty && reviewCount == 0)
          Text(
            'No reviews yet.',
            style: context.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          )
        else
          for (final review in preview) ...[
            VenueReviewTile(review: review),
            10.h,
          ],
      ],
    );
  }
}

class _ViewAllButton extends StatelessWidget {
  const _ViewAllButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        padding: const .symmetric(horizontal: 4),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Text(
            'View all',
            style: context.textTheme.labelLarge?.copyWith(fontWeight: .w800),
          ),
          2.w,
          const Icon(Icons.arrow_forward_rounded, size: 16),
        ],
      ),
    );
  }
}

class RefundPolicySection extends StatelessWidget {
  const RefundPolicySection({super.key});

  @override
  Widget build(BuildContext context) {
    final doc = LegalDoc.of(.refunds);
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          'Refund policy',
          style: context.textTheme.titleMedium?.copyWith(fontWeight: .w800),
        ),
        10.h,
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            border: Border.all(color: AppColors.outline),
          ),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              for (final section in doc.sections) ...[
                Text(
                  section.heading,
                  style: context.textTheme.titleSmall?.copyWith(
                    fontWeight: .w800,
                    fontSize: 14,
                  ),
                ),
                4.h,
                Text(
                  section.body,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textBody,
                    height: 1.4,
                  ),
                ),
                if (section != doc.sections.last) 12.h,
              ],
            ],
          ).paddingAll(14),
        ),
      ],
    );
  }
}

class VenueReviewTile extends StatelessWidget {
  const VenueReviewTile({super.key, required this.review});

  final AreanaReview review;

  @override
  Widget build(BuildContext context) {
    final name = review.userName.trim().isEmpty ? 'Player' : review.userName;
    final date = _reviewDate(review.createdAt);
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
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primarySoft,
                child: Text(
                  name.characters.first.toUpperCase(),
                  style: context.textTheme.titleSmall?.copyWith(
                    color: AppColors.primary,
                    fontWeight: .w800,
                  ),
                ),
              ),
              10.w,
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    name,
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: .w800,
                      fontSize: 14,
                    ),
                  ),
                  if (date.isNotEmpty) ...[
                    2.h,
                    Text(
                      date,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ).expand(),
              Row(
                children: [
                  const RatingStar(size: 16),
                  4.w,
                  Text(
                    '${review.rating}',
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: .w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (review.comment != null && review.comment!.trim().isNotEmpty) ...[
            10.h,
            Text(
              review.comment!,
              style: context.textTheme.bodyMedium?.copyWith(
                color: AppColors.textBody,
                height: 1.4,
              ),
            ),
          ],
          if (review.ownerReply != null &&
              review.ownerReply!.trim().isNotEmpty) ...[
            10.h,
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const .all(10),
                child: Text(
                  'Owner: ${review.ownerReply!}',
                  style: context.textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ),
            ),
          ],
        ],
      ).paddingAll(14),
    );
  }
}

class RelatedVenuesSection extends StatelessWidget {
  const RelatedVenuesSection({super.key, required this.venues});

  final List<Venue> venues;

  @override
  Widget build(BuildContext context) {
    if (venues.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          'Recommended venues',
          style: context.textTheme.titleMedium?.copyWith(fontWeight: .w800),
        ),
        12.h,
        SizedBox(
          height: 198,
          child: ListView.separated(
            scrollDirection: .horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: venues.length,
            separatorBuilder: (_, _) => 12.w,
            itemBuilder: (context, index) {
              return _RelatedVenueCard(venue: venues[index]);
            },
          ),
        ),
      ],
    );
  }
}

class _RelatedVenueCard extends StatelessWidget {
  const _RelatedVenueCard({required this.venue});

  final Venue venue;

  @override
  Widget build(BuildContext context) {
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
                  CacheImage(
                    url: venue.coverUrl,
                    height: 112,
                    width: 168,
                    memCacheWidth: 400,
                    errorWidget: CourtHeroCanvas(
                      color: venue.heroColor,
                      height: 112,
                      showGradient: false,
                    ),
                  ).onTap(
                    () => VenueNavigation.openDetail(
                      context,
                      venue,
                      replace: true,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: _RelatedFavoriteButton(venueId: venue.id),
                  ),
                ],
              ),
            ),
          ),
          8.h,
          GestureDetector(
            behavior: .opaque,
            onTap: () =>
                VenueNavigation.openDetail(context, venue, replace: true),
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

class _RelatedFavoriteButton extends StatelessWidget {
  const _RelatedFavoriteButton({required this.venueId});

  final String venueId;

  @override
  Widget build(BuildContext context) {
    final profile = _maybeRead<ProfileCubit>(context);
    if (profile == null) {
      return _FavoriteDisc(saved: false, onTap: () {});
    }
    return BlocBuilder<ProfileCubit, ProfileState>(
      bloc: profile,
      buildWhen: (previous, current) =>
          previous.isVenueSaved(venueId) != current.isVenueSaved(venueId),
      builder: (context, state) {
        return _FavoriteDisc(
          saved: state.isVenueSaved(venueId),
          onTap: () => _toggle(context, profile),
        );
      },
    );
  }

  Future<void> _toggle(BuildContext context, ProfileCubit profile) async {
    final session = _maybeRead<SessionCubit>(context);
    if (session != null && !session.state.isAuthenticated) {
      context.push(AppRoutes.login);
      return;
    }
    await profile.toggleSavedVenue(venueId);
  }
}

T? _maybeRead<T extends StateStreamableSource<Object?>>(BuildContext context) {
  try {
    return BlocProvider.of<T>(context);
  } on FlutterError {
    return null;
  }
}

class _FavoriteDisc extends StatelessWidget {
  const _FavoriteDisc({required this.saved, required this.onTap});

  final bool saved;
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

String _reviewDate(String raw) {
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return '';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
}
