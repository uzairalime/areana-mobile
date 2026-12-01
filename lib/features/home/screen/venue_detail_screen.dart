import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/venue_navigation.dart';
import '../../../core/media_slider/custom_image_carousel.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/venue_map_view.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/cubit/profile_state.dart';
import '../../profile/venue_favorite.dart';
import '../../../core/deep_link/deep_link_uri.dart';
import '../../profile/widgets/profile_scope.dart';
import '../cubit/venue_detail_cubit.dart';
import '../model/areana_models.dart';
import '../model/venue.dart';
import '../widgets/venue_detail_sections.dart';
import '../widgets/venue_detail_shimmer.dart';
import '../widgets/venue_rating_line.dart';

/// A shared link opens with only an id. Once the detail loads, use it.
Venue _displayVenue(Venue route, AreanaVenue? live) {
  if (route.name.isNotEmpty || live == null || live.name.isEmpty) return route;
  return live.toVenue();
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
                          ),
                        );
                      },
                    ),
                  ),
                  SliverPadding(
                    padding: const .fromLTRB(20, 18, 20, 28),
                    sliver: SliverToBoxAdapter(
                      child: BlocBuilder<VenueDetailCubit, VenueDetailState>(
                        builder: (context, detailState) {
                          final detail = detailState.detail;
                          final live = detail?.venue;
                          final shown = _displayVenue(venue, live);
                          final rating = shown.rating;
                          final reviewCount = shown.reviewCount;
                          return Column(
                            crossAxisAlignment: .start,
                            children: [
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
                              12.h,
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  if (shown.sport.isNotEmpty)
                                    _Chip(
                                      label: shown.sport,
                                      background: AppColors.primarySoft,
                                      foreground: AppColors.primary,
                                    ),
                                  const _Chip(
                                    label: 'Pay at ground',
                                    background: AppColors.accentSoft,
                                    foreground: AppColors.payBadgeText,
                                  ),
                                ],
                              ),
                              if (rating > 0) ...[
                                12.h,
                                VenueRatingLine(
                                  rating: rating,
                                  reviewCount: reviewCount,
                                ),
                              ],
                              AppSizes.spaceLg.h,
                              if (detail != null)
                                VenueCourtsSection(detail: detail)
                              else if (detailState.status.isLoading)
                                const VenueCourtsShimmer()
                              else
                                const SizedBox.shrink(),
                              if (shown.description.isNotEmpty) ...[
                                AppSizes.spaceLg.h,
                                Text(
                                  'About',
                                  style: context.textTheme.titleMedium
                                      ?.copyWith(fontWeight: .w800),
                                ),
                                8.h,
                                Text(
                                  shown.description,
                                  style: context.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textBody,
                                    height: 1.45,
                                  ),
                                ),
                              ],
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
                              if (shown.amenities.isNotEmpty) ...[
                                AppSizes.spaceLg.h,
                                Text(
                                  'Amenities',
                                  style: context.textTheme.titleMedium
                                      ?.copyWith(fontWeight: .w800),
                                ),
                                10.h,
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final amenity in shown.amenities)
                                      DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: AppColors.surface,
                                          borderRadius: BorderRadius.circular(
                                            AppSizes.radiusPill,
                                          ),
                                          border: Border.all(
                                            color: AppColors.outline,
                                          ),
                                        ),
                                        child:
                                            Text(
                                              amenity,
                                              style: context
                                                  .textTheme
                                                  .labelMedium
                                                  ?.copyWith(
                                                    fontWeight: .w600,
                                                    fontSize: 12,
                                                  ),
                                            ).paddingSymmetric(
                                              horizontal: 12,
                                              vertical: 8,
                                            ),
                                      ),
                                  ],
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
                  venue: _displayVenue(venue, detailState.detail?.venue),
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

  Future<void> _share() async {
    final venue = widget.venue;
    final text = venueShareText(
      name: venue.name,
      location: venue.location,
      venueId: venue.id,
    );
    try {
      await Share.share(text, subject: venue.name);
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Venue details copied')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final venue = widget.venue;
    final location = venue.location.trim();
    return CustomImageCarousel(
      urls: venue.imageUrls,
      height: 320,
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
                icon: Icons.ios_share_rounded,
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
        height: 320,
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

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Text(
        label,
        style: context.textTheme.labelMedium?.copyWith(
          color: foreground,
          fontWeight: .w800,
          fontSize: 12,
        ),
      ).paddingSymmetric(horizontal: 10, vertical: 5),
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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(color: AppColors.outline),
      ),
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
      ).paddingSymmetric(horizontal: 14, vertical: 12),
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
