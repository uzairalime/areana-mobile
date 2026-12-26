import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/cache_image.dart';
import '../../../core/utils/money_format.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../model/areana_models.dart';
import '../model/sport_game.dart';

/// Court row used on venue detail and on the booking court picker.
/// Detail cards stay informational; booking cards pass [onTap] to select.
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
    final sport = SportGame.match(court.sport);
    final setting = court.indoor ? 'Indoor' : 'Outdoor';
    return AppCard(
      selected: selected,
      onTap: onTap,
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
              6.h,
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _CourtMetaChip(
                    icon: sport?.icon ?? Icons.sports,
                    label: court.sport.isEmpty ? 'Sport' : court.sport,
                  ),
                  _CourtMetaChip(
                    icon: court.indoor
                        ? Icons.house_outlined
                        : Icons.wb_sunny_outlined,
                    label: setting,
                  ),
                ],
              ),
              6.h,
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
    );
  }
}

class _CourtMetaChip extends StatelessWidget {
  const _CourtMetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Icon(icon, size: 13, color: AppColors.primary),
          4.w,
          Text(
            label,
            style: context.textTheme.labelSmall?.copyWith(
              fontWeight: .w700,
              fontSize: 11,
            ),
          ),
        ],
      ).paddingSymmetric(horizontal: 8, vertical: 4),
    );
  }
}
