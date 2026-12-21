import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/venue_share.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_icons.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/venue_navigation.dart';
import '../../../core/media_slider/custom_image_carousel.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/venue_map_view.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/cubit/profile_state.dart';
import '../../profile/venue_favorite.dart';
import '../../profile/widgets/profile_scope.dart';
import '../cubit/venue_detail_cubit.dart';
import '../model/areana_models.dart';
import '../model/venue.dart';
import '../model/venue_about.dart';
import '../widgets/amenity_chips.dart';
import '../widgets/venue_detail_sections.dart';
import '../widgets/venue_detail_shimmer.dart';
import '../widgets/venue_rating_line.dart';

/// A shared link opens with only an id. Once the detail loads, use it.
/// A card already has a name, but its gallery can be a short list, so the
/// detail response still supplies the photos and clips.
/// Cheapest court hour. A saved venue has no list price, so the detail
/// response's courts are the source once they arrive.
int _fromPrice(Venue route, AreanaVenue? live, List<AreanaCourt> courts) {
  var cheapest = 0;
  for (final court in courts) {
    final price = court.pricePerHour;
    if (price <= 0) continue;
    if (cheapest == 0 || price < cheapest) cheapest = price;
  }
  if (cheapest > 0) return cheapest;
  if (route.priceFrom > 0) return route.priceFrom;
  final listed = live?.fromPrice?.round() ?? 0;
  return listed > 0 ? listed : route.priceFrom;
}

Venue _displayVenue(
  Venue route,
  AreanaVenue? live, {
  List<AreanaCourt> courts = const [],
}) {
  if (live == null || live.name.isEmpty) return route;
  final fresh = live.toVenue();
  if (route.name.isEmpty) {
    return Venue(
      id: fresh.id,
      name: fresh.name,
      sport: fresh.sport,
      location: fresh.location,
      priceFrom: _fromPrice(route, live, courts),
      amenities: fresh.amenities,
      nextSlot: fresh.nextSlot,
      heroColor: fresh.heroColor,
      description: fresh.description,
      rating: fresh.rating,
      reviewCount: fresh.reviewCount,
      openHours: fresh.openHours,
      courtsLabel: fresh.courtsLabel,
      latitude: fresh.latitude,
      longitude: fresh.longitude,
      imageUrls: fresh.imageUrls,
      videoUrls: fresh.videoUrls,
    );
  }
  return Venue(
    id: route.id,
    name: route.name,
    sport: route.sport,
    location: route.location,
    priceFrom: _fromPrice(route, live, courts),
    amenities: fresh.amenities.isNotEmpty ? fresh.amenities : route.amenities,
    nextSlot: route.nextSlot,
    heroColor: route.heroColor,
    description: route.description,
    rating: route.rating,
    reviewCount: route.reviewCount,
    openHours: route.openHours,
    courtsLabel: route.courtsLabel,
    latitude: route.latitude,
    longitude: route.longitude,
    imageUrls: fresh.imageUrls.isNotEmpty ? fresh.imageUrls : route.imageUrls,
    videoUrls: fresh.videoUrls.isNotEmpty ? fresh.videoUrls : route.videoUrls,
  );
}

class VenueDetailScreen extends StatelessWidget {
  const VenueDetailScreen({super.key, required this.venue});

  final Venue venue;

  static Venue? resolve(GoRouterState state) {
    final extra = state.extra;
    if (extra is Venue) return extra;
    // Deep link without a passed venue: the detail cubit (route
    // provided) loads courts/reviews by id; the header falls back to
    // an empty row until a detail-driven header lands. Never fall
    // back to mock data.
    final id = state.pathParameters['id'];
    if (id == null || id.isEmpty) return null;
    return Venue(
      id: id,
      name: '',
      sport: '',
      location: '',
      priceFrom: 0,
      amenities: const [],
      nextSlot: '',
      heroColor: AppColors.primary,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ProfileScope(
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: BlocBuilder<VenueDetailCubit, VenueDetailState>(
                      buildWhen: (previous, current) =>
                          previous.detail != current.detail,
                      builder: (context, detailState) {
                        return _DetailCarousel(
                          venue: _displayVenue(
                            venue,
                            detailState.detail?.venue,
                            courts: detailState.detail?.courts ?? const [],
                          ),
                        );
                      },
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
                      child: BlocBuilder<VenueDetailCubit, VenueDetailState>(
                        builder: (context, detailState) {
                          final detail = detailState.detail;
                          final live = detail?.venue;
                          final shown = _displayVenue(
                            venue,
                            live,
                            courts: detail?.courts ?? const [],
                          );
                          final rating = shown.rating;
                          final reviewCount = shown.reviewCount;
                          final courts =
                              detail?.courts ?? const <AreanaCourt>[];
                          final sports = venueSportLabels(
                            sport: shown.sport,
                            sports: live?.sports ?? const [],
                            courts: courts,
                          );
                          final about = venueAboutText(
                            name: shown.name,
                            location: shown.location,
                            sport: shown.sport,
                            description: shown.description,
                            amenities: shown.amenities,
                            courts: courts,
                          );
                          return Column(
                            crossAxisAlignment: .start,
                            children: [
                              if (sports.isNotEmpty) ...[
                                SportTypeChips(sports: sports),
                                12.h,
                              ],
                              Text(
                                shown.name,
                                style: context.textTheme.headlineMedium
                                    ?.copyWith(
                                      fontSize: 26,
                                      fontWeight: .w800,
                                      height: 1.15,
                                      letterSpacing: -0.5,
                                    ),
                              ),
                              if (about.isNotEmpty) ...[
                                12.h,
                                Text(
                                  about,
                                  style: context.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textBody,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                              if (rating > 0) ...[
                                12.h,
                                VenueRatingLine(
                                  rating: rating,
                                  reviewCount: reviewCount,
                                ),
                              ],
                              if (shown.amenities.isNotEmpty) ...[
                                AppSizes.spaceLg.h,
                                AmenitySection(amenities: shown.amenities),
                              ],
                              AppSizes.spaceLg.h,
                              if (detail != null)
                                VenueCourtsSection(detail: detail)
                              else if (detailState.status.isLoading)
                                const VenueCourtsShimmer()
                              else
                                const SizedBox.shrink(),
                              if (shown.openHours.isNotEmpty) ...[
                                AppSizes.spaceLg.h,
                                Text(
                                  'Hours',
                                  style: context.textTheme.titleMedium
                                      ?.copyWith(fontWeight: .w800),
                                ),
                                10.h,
                                _InfoRow(
                                  icon: Icons.schedule_rounded,
                                  label: 'Open',
                                  value: shown.openHours,
                                ),
                              ],
                              if (detailState.relatedStatus.isLoading &&
                                  detailState.related.isEmpty) ...[
                                AppSizes.spaceLg.h,
                                const RelatedVenuesShimmer(),
                              ] else if (detailState.related.isNotEmpty) ...[
                                AppSizes.spaceLg.h,
                                RelatedVenuesSection(
                                  venues: detailState.related,
                                ),
                              ],
                              AppSizes.spaceLg.h,
                              VenueMapCard(
                                title: 'Location',
                                subtitle: shown.location,
                                venues: [shown],
                                height: 190,
                              ),
                              AppSizes.spaceLg.h,
                              if (detailState.status.isLoading &&
                                  detailState.reviews.isEmpty)
                                const VenueReviewsPreviewShimmer()
                              else
                                VenueReviewsSection(
                                  reviews: detailState.reviews,
                                  hasMore: detailState.hasMoreReviews,
                                  reviewCount: reviewCount,
                                  onSeeMore: () {
                                    AppHaptics.selection();
                                    context.push(
                                      '${AppRoutes.venueDetail}/${venue.id}/reviews',
                                      extra: shown,
                                    );
                                  },
                                ),
                              AppSizes.spaceLg.h,
                              const RefundPolicySection(),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            BlocBuilder<VenueDetailCubit, VenueDetailState>(
              buildWhen: (previous, current) =>
                  previous.detail != current.detail,
              builder: (context, detailState) {
                return _DetailStickyBar(
                  venue: _displayVenue(
                    venue,
                    detailState.detail?.venue,
                    courts: detailState.detail?.courts ?? const [],
                  ),
                );
              },
            ),
          ],
        ),
      ).annotatedRegion(.dark),
    );
  }
}

class _DetailCarousel extends StatefulWidget {
  const _DetailCarousel({required this.venue});

  final Venue venue;

  @override
  State<_DetailCarousel> createState() => _DetailCarouselState();
}

class _DetailCarouselState extends State<_DetailCarousel> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfileCubit>().ensureSavedVenueIds();
    });
  }

  Future<void> _favorite() => onVenueFavoriteTap(context, widget.venue.id);

  Future<void> _share() {
    final venue = widget.venue;
    return shareVenue(
      context,
      name: venue.name,
      location: venue.location,
      venueId: venue.id,
    );
  }

  @override
  Widget build(BuildContext context) {
    final venue = widget.venue;
    final location = venue.location.trim();
    final mediaHeight = venueCarouselHeight(context);
    return CustomImageCarousel(
      urls: venue.imageUrls,
      videoUrls: venue.videoUrls,
      height: mediaHeight,
      showActions: true,
      heroTagPrefix: 'venue-${venue.id}',
      onBack: () {
        AppHaptics.selection();
        context.pop();
      },
      topRight: BlocBuilder<ProfileCubit, ProfileState>(
        buildWhen: (previous, current) =>
            previous.isVenueSaved(venue.id) != current.isVenueSaved(venue.id) ||
            previous.isFavoriteBusy(venue.id) !=
                current.isFavoriteBusy(venue.id),
        builder: (context, profile) {
          final saved = profile.isVenueSaved(venue.id);
          final busy = profile.isFavoriteBusy(venue.id);
          return Row(
            mainAxisSize: .min,
            children: [
              _HeroIconButton(
                icon: saved
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: saved ? AppColors.error : Colors.white,
                tooltip: saved ? 'Saved' : 'Save',
                onTap: busy ? null : _favorite,
              ),
              8.w,
              _HeroIconButton(
                icon: AppIcons.share,
                tooltip: 'Share',
                onTap: _share,
              ),
            ],
          );
        },
      ),
      bottomLeft: location.isEmpty ? null : _ImageLocation(label: location),
      fallback: CourtHeroCanvas(
        color: venue.heroColor,
        height: mediaHeight,
        showGradient: false,
      ),
    );
  }
}

class _HeroIconButton extends StatelessWidget {
  const _HeroIconButton({
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.color = Colors.white,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child:
          DecoratedBox(
            decoration: const BoxDecoration(
              color: Colors.black45,
              shape: .circle,
            ),
            child: Padding(
              padding: const .all(10),
              child: Icon(icon, color: color, size: 20),
            ),
          ).onTap(
            onTap == null
                ? null
                : () {
                    AppHaptics.selection();
                    onTap!();
                  },
          ),
    );
  }
}

class _ImageLocation extends StatelessWidget {
  const _ImageLocation({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.location_on_rounded, size: 14, color: Colors.white),
          4.w,
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: .ellipsis,
              style: context.textTheme.labelMedium?.copyWith(
                color: Colors.white,
                fontWeight: .w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ).paddingSymmetric(horizontal: 10, vertical: 6),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          10.w,
          Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                label,
                style: context.textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              2.h,
              Text(
                value,
                style: context.textTheme.titleSmall?.copyWith(
                  fontWeight: .w700,
                ),
              ),
            ],
          ).expand(),
        ],
      ),
    );
  }
}

class _DetailStickyBar extends StatelessWidget {
  const _DetailStickyBar({required this.venue});

  final Venue venue;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.outline)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0F0D1B14),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const .fromLTRB(20, 12, 20, 16),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(
                    'From',
                    style: context.textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  2.h,
                  Row(
                    crossAxisAlignment: .end,
                    children: [
                      Text(
                        MoneyFormat.pkr(venue.priceFrom),
                        style: context.textTheme.titleLarge?.copyWith(
                          fontSize: 22,
                          fontWeight: .w800,
                        ),
                      ),
                      4.w,
                      Text(
                        '/hr',
                        style: context.textTheme.labelMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              SizedBox(
                width: 148,
                height: 48,
                child: AppButton(
                  label: 'Book slot',
                  showArrow: false,
                  onPressed: () => VenueNavigation.openBookSlot(context, venue),
                  minimumSize: const Size(148, 48),
                  shape: const StadiumBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
