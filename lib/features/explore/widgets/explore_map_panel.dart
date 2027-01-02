import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/muted_loop_video.dart';
import '../../../core/services/locator.dart';
import '../../../core/services/location/location_cubit.dart';
import '../../../core/l10n/app_copy.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/map_directions.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/rating_star.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/cubit/profile_state.dart';
import '../../profile/venue_favorite.dart';
import '../../../core/utils/venue_map_clustering.dart';
import '../../../core/widgets/venue_map_view.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../../home/model/venue.dart';

/// Explore Map tab — sport pins, clusters, and the selected-venue card.
class ExploreMapPanel extends StatefulWidget {
  const ExploreMapPanel({
    super.key,
    required this.venues,
    required this.onViewVenue,
    this.focus,
    this.initialCenter,
    this.initialZoom,
    this.cameraFitNonce = 0,
    this.onViewportChanged,
    this.showBackToOrigin = false,
    this.backToOriginLabel = '',
    this.onBackToOrigin,
    this.overlayTop = 12,
  });

  final List<Venue> venues;
  final ValueChanged<Venue> onViewVenue;
  final LatLng? focus;
  final LatLng? initialCenter;
  final double? initialZoom;
  final int cameraFitNonce;
  final ValueChanged<MapViewport>? onViewportChanged;
  final bool showBackToOrigin;
  final String backToOriginLabel;
  final VoidCallback? onBackToOrigin;

  /// Clears the floating search and tabs so controls stay on the map.
  final double overlayTop;

  @override
  State<ExploreMapPanel> createState() => _ExploreMapPanelState();
}

class _ExploreMapPanelState extends State<ExploreMapPanel> {
  Venue? _selected;

  @override
  void didUpdateWidget(covariant ExploreMapPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final selected = _selected;
    if (selected == null) return;
    final stillThere = widget.venues.any((venue) => venue.id == selected.id);
    if (!stillThere) _selected = null;
  }

  void _select(Venue venue) {
    AppHaptics.selection();
    setState(() => _selected = venue);
  }

  void _clear() {
    if (_selected == null) return;
    setState(() => _selected = null);
  }

  Future<LatLng?> _myLocation() async {
    final cubit = getIt<LocationCubit>();
    await cubit.requestAccess();
    final position = cubit.state.position;
    if (position == null || !position.isValid) {
      if (!mounted) return null;
      // Location off / blocked: Settings already opened. Other failures
      // still get a short snackbar.
      if (cubit.state.needsSettings) return null;
      final message = cubit.state.errorMessage;
      if (message.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
        );
      }
      return null;
    }
    return LatLng(position.latitude, position.longitude);
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return Stack(
      fit: .expand,
      children: [
        VenueMapView(
          venues: widget.venues,
          onVenueTap: _select,
          showControls: true,
          controlsTop: widget.overlayTop,
          enableClustering: true,
          focus: widget.focus,
          initialCenter: widget.initialCenter,
          initialZoom: widget.initialZoom,
          zoomOut: widget.initialZoom == null ? 1 : 0,
          cameraFitNonce: widget.cameraFitNonce,
          onViewportChanged: widget.onViewportChanged,
          selectedVenueId: selected?.id,
          onBackgroundTap: _clear,
          resolveMyLocation: _myLocation,
        ),
        if (widget.showBackToOrigin && widget.backToOriginLabel.isNotEmpty)
          Positioned(
            top: widget.overlayTop,
            left: 16,
            right: 16,
            child: Align(
              alignment: Alignment.topCenter,
              child: _BackToOriginCard(
                label: widget.backToOriginLabel,
                onTap: () {
                  AppHaptics.selection();
                  _clear();
                  widget.onBackToOrigin?.call();
                },
              ),
            ),
          ),
        if (selected != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 108,
            child: VenueMapPreviewCard(
              key: ValueKey(selected.id),
              venue: selected,
              onView: () {
                AppHaptics.selection();
                widget.onViewVenue(selected);
              },
            ),
          ),
      ],
    );
  }
}

class VenueMapPreviewCard extends StatelessWidget {
  const VenueMapPreviewCard({
    super.key,
    required this.venue,
    required this.onView,
  });

  final Venue venue;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final place = venue.location.trim();
    return Material(
      color: AppColors.surface,
      elevation: 10,
      shadowColor: AppColors.shadow.withValues(alpha: 0.22),
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onView,
        borderRadius: BorderRadius.circular(20),
        child: Row(
          crossAxisAlignment: .start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(20),
              ),
              child: SizedBox(
                width: 104,
                height: 84,
                child: Stack(
                  fit: .expand,
                  children: [
                    VenueCover(
                      imageUrl: venue.coverUrl,
                      videoUrl: venue.videoUrl,
                      width: 104,
                      height: 84,
                      memCacheWidth: 280,
                      fallback: CourtHeroCanvas(
                        color: venue.heroColor,
                        height: 84,
                        showGradient: false,
                      ),
                    ),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: _MapFavorite(venueId: venue.id),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const .fromLTRB(12, 8, 12, 8),
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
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
                            ),
                          ),
                          if (venue.reviewCount > 0) ...[
                            4.w,
                            Text(
                              '(${venue.reviewCount})',
                              style: context.textTheme.labelMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                      4.h,
                    ],
                    Text(
                      venue.name,
                      maxLines: 2,
                      overflow: .ellipsis,
                      style: context.textTheme.titleSmall?.copyWith(
                        fontWeight: .w800,
                        height: 1.15,
                      ),
                    ),
                    if (place.isNotEmpty) ...[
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
                            place,
                            maxLines: 1,
                            overflow: .ellipsis,
                            style: context.textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ).expand(),
                        ],
                      ),
                    ],
                    6.h,
                    Text(
                      'From ${MoneyFormat.pkr(venue.priceFrom)}',
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: context.textTheme.labelLarge?.copyWith(
                        fontWeight: .w800,
                      ),
                    ),
                    6.h,
                    GestureDetector(
                      onTap: () {
                        AppHaptics.selection();
                        if (venue.hasCoordinates) {
                          MapDirections.openVenue(venue);
                        } else {
                          MapDirections.openQuery(
                            [venue.name, venue.location]
                                .where((part) => part.trim().isNotEmpty)
                                .join(', '),
                          );
                        }
                      },
                      child: Text(
                        AppCopy.directions,
                        style: context.textTheme.labelLarge?.copyWith(
                          color: AppColors.primary,
                          fontWeight: .w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapFavorite extends StatelessWidget {
  const _MapFavorite({required this.venueId});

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
      return const _HeartDisc(saved: false);
    }
    return BlocBuilder<ProfileCubit, ProfileState>(
      bloc: profile,
      buildWhen: (previous, current) =>
          previous.isVenueSaved(venueId) != current.isVenueSaved(venueId) ||
          previous.isFavoriteBusy(venueId) != current.isFavoriteBusy(venueId),
      builder: (context, state) {
        final busy = state.isFavoriteBusy(venueId);
        return _HeartDisc(
          saved: state.isVenueSaved(venueId),
          onTap: busy ? null : () => onVenueFavoriteTap(context, venueId),
        );
      },
    );
  }
}

class _HeartDisc extends StatelessWidget {
  const _HeartDisc({required this.saved, this.onTap});

  final bool saved;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface.withValues(alpha: 0.94),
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
          width: 28,
          height: 28,
          child: Icon(
            saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            size: 15,
            color: saved ? AppColors.error : AppColors.text,
          ),
        ),
      ),
    );
  }
}

class _BackToOriginCard extends StatelessWidget {
  const _BackToOriginCard({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 8,
      shadowColor: AppColors.shadow.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        child: Padding(
          padding: const .symmetric(horizontal: 18, vertical: 14),
          child: Row(
            mainAxisSize: .min,
            children: [
              const Icon(
                Icons.undo_rounded,
                size: 22,
                color: AppColors.primary,
              ),
              10.w,
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 240),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: .w800,
                    fontSize: 16,
                    height: 1.1,
                    color: AppColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
