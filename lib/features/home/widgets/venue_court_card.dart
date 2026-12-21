import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/cache_image.dart';
import '../../../core/utils/money_format.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../model/areana_models.dart';

/// Court row used on venue detail and on the booking court picker.
class VenueCourtCard extends StatelessWidget {
  const VenueCourtCard({
    super.key,
    required this.court,
    required this.coverUrl,
    required this.heroColor,
    this.selected = false,
    this.onTap,
  });

  final AreanaCourt court;
  final String coverUrl;
  final Color heroColor;
  final bool selected;
  final VoidCallback? onTap;

  String get _thumbUrl {
    for (final url in court.images) {
      final trimmed = url.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return coverUrl;
  }

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? AppColors.selectedSoft : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.outline,
          width: selected ? 1.5 : 1,
        ),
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
                  memCacheWidth: 168,
                  errorWidget: CourtHeroCanvas(
                    color: heroColor,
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
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: card,
      ),
    );
  }
}
