import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_icons.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/custom_image_carousel.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/venue_navigation.dart';
import '../../../core/utils/venue_share.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/cubit/profile_state.dart';
import '../../profile/venue_favorite.dart';
import '../model/venue.dart';

class VenueDetailCarousel extends StatefulWidget {
  const VenueDetailCarousel({super.key, required this.venue});

  final Venue venue;

  @override
  State<VenueDetailCarousel> createState() => _VenueDetailCarouselState();
}

class _VenueDetailCarouselState extends State<VenueDetailCarousel> {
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
      slug: venue.slug,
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

class VenueDetailInfoRow extends StatelessWidget {
  const VenueDetailInfoRow({
    super.key,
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

class VenueDetailStickyBar extends StatelessWidget {
  const VenueDetailStickyBar({super.key, required this.venue});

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
                      if (venue.hasDiscountedPrice) ...[
                        8.w,
                        Text(
                          MoneyFormat.pkr(venue.originalPriceFrom),
                          style: context.textTheme.labelMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: .w600,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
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
