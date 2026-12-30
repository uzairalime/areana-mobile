import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/cache_image.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/app_haptics.dart';
import '../model/areana_models.dart';
import '../model/offer_pricing.dart';

import 'package:go_router/go_router.dart';

class HomeOffersSection extends StatelessWidget {
  const HomeOffersSection({super.key, required this.offers});

  final List<AreanaOffer> offers;

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          'Offers',
          style: context.textTheme.titleMedium?.copyWith(fontWeight: .w800),
        ),
        4.h,
        Text(
          'Applied automatically when you book. No code needed.',
          style: context.textTheme.bodySmall?.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        12.h,
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: .horizontal,
            itemCount: offers.length,
            separatorBuilder: (_, _) => 12.w,
            itemBuilder: (context, index) {
              final offer = offers[index];
              return _OfferCard(offer: offer);
            },
          ),
        ),
      ],
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer});

  final AreanaOffer offer;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          onTap: () {
            AppHaptics.selection();
            context.push('${AppRoutes.venueDetail}/${offer.venueId}');
          },
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              border: Border.all(color: AppColors.outline),
            ),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppSizes.radiusLg),
                  ),
                  child: SizedBox(
                    height: 88,
                    width: double.infinity,
                    child: offer.image == null || offer.image!.isEmpty
                        ? const ColoredBox(color: AppColors.primarySoft)
                        : CacheImage(url: offer.image!, height: 88),
                  ),
                ),
                Padding(
                  padding: const .fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Text(
                        headlineOfferLabel(
                              PricedOffer(
                                kind: offer.kind,
                                normalValue: offer.normalValue,
                                peakValue: offer.peakValue,
                              ),
                            ) ??
                            offer.label,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: context.textTheme.labelMedium?.copyWith(
                          color: AppColors.primary,
                          fontWeight: .w800,
                        ),
                      ),
                      2.h,
                      Text(
                        offer.title,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: context.textTheme.titleSmall?.copyWith(
                          fontWeight: .w800,
                        ),
                      ),
                      2.h,
                      Text(
                        [
                          if ((offer.venueName ?? '').isNotEmpty)
                            offer.venueName,
                          if ((offer.city ?? '').isNotEmpty) offer.city,
                          offer.validityLabel,
                        ].whereType<String>().join(' · '),
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: context.textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
