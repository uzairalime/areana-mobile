import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/venue_map_view.dart';
import '../../profile/widgets/profile_scope.dart';
import '../cubit/venue_detail_cubit.dart';
import '../model/areana_models.dart';
import '../model/venue.dart';
import '../model/venue_about.dart';
import '../widgets/amenity_chips.dart';
import '../widgets/venue_detail_chrome.dart';
import '../widgets/venue_detail_sections.dart';
import '../widgets/venue_detail_shimmer.dart';
import '../widgets/venue_faq_section.dart';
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
      slug: fresh.slug,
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
    slug: fresh.slug ?? route.slug,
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
                        return VenueDetailCarousel(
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
                          final faqs = detail?.faqs ?? const <AreanaVenueFaq>[];
                          return Column(
                            crossAxisAlignment: .start,
                            children: [
                              if (sports.isNotEmpty) ...[
                                SportTypeChips(sports: sports),
                                12.h,
                              ],
                              if (detail?.liveOffer != null) ...[
                                _LiveOfferBanner(offer: detail!.liveOffer!),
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
                              if (shown.openHours.isNotEmpty) ...[
                                AppSizes.spaceLg.h,
                                Text(
                                  'Hours',
                                  style: context.textTheme.titleMedium
                                      ?.copyWith(fontWeight: .w800),
                                ),
                                10.h,
                                VenueDetailInfoRow(
                                  icon: Icons.schedule_rounded,
                                  label: 'Open',
                                  value: shown.openHours,
                                ),
                              ],
                              AppSizes.spaceLg.h,
                              VenueMapCard(
                                title: 'Location',
                                subtitle: shown.location,
                                venues: [shown],
                                height: 190,
                              ),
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
                              const RefundPolicySection(),
                              if (faqs.isNotEmpty) ...[
                                AppSizes.spaceLg.h,
                                VenueFaqSection(faqs: faqs),
                              ],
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
                return VenueDetailStickyBar(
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

class _LiveOfferBanner extends StatelessWidget {
  const _LiveOfferBanner({required this.offer});

  final AreanaOffer offer;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const .all(12),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              offer.title,
              style: context.textTheme.titleSmall?.copyWith(
                fontWeight: .w800,
                color: AppColors.primary,
              ),
            ),
            4.h,
            Text(
              '${offer.label} · ${offer.validityLabel}',
              style: context.textTheme.bodySmall?.copyWith(
                color: AppColors.textBody,
              ),
            ),
            4.h,
            Text(
              'Applied automatically at booking. A promo code can still apply after this offer.',
              style: context.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
