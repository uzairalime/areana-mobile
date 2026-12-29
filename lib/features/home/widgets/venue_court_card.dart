import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/cache_image.dart';
import '../../../core/utils/money_format.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../model/areana_models.dart';
import '../model/sport_game.dart';
import 'amenity_chips.dart';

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
  }) : compact = false;

  /// Venue detail: one chip with sport icon, sport type, and indoor or outdoor.
  const VenueCourtCard.detail({super.key, required this.court})
    : coverUrl = '',
      heroColor = AppColors.primary,
      selected = false,
      onTap = null,
      compact = true;

  final AreanaCourt court;
  final String coverUrl;
  final Color heroColor;
  final bool selected;
  final VoidCallback? onTap;
  final bool compact;

  String get _thumbUrl {
    for (final url in court.images) {
      final trimmed = url.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return coverUrl;
  }

  String get _sportLabel {
    final sport = SportGame.match(court.sport);
    if (sport != null) return sport.label;
    return court.sport.trim().isEmpty ? 'Sport' : court.sport;
  }

  IconData get _sportIcon => SportGame.match(court.sport)?.icon ?? Icons.sports;

  IconData get _settingIcon =>
      court.indoor ? Icons.house_outlined : Icons.wb_sunny_outlined;

  String get _settingLabel => court.indoor ? 'Indoor' : 'Outdoor';

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return AppCard(
        child: Align(
          alignment: .centerLeft,
          child: VenueMetaChip(
            icon: _sportIcon,
            label: '$_sportLabel · $_settingLabel',
          ),
        ),
      );
    }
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
                  _CourtMetaChip(icon: _sportIcon, label: _sportLabel),
                  _CourtMetaChip(icon: _settingIcon, label: _settingLabel),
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
