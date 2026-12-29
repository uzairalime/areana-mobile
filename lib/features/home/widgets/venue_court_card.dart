import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../model/areana_models.dart';
import '../model/sport_game.dart';

/// Compact court choice: sport icon, sport type, and indoor or outdoor.
class VenueCourtCard extends StatelessWidget {
  const VenueCourtCard({
    super.key,
    required this.court,
    this.selected = false,
    this.onTap,
  });

  final AreanaCourt court;
  final bool selected;
  final VoidCallback? onTap;

  String get _sportLabel {
    final sport = SportGame.match(court.sport);
    if (sport != null) return sport.label;
    return court.sport.trim().isEmpty ? 'Sport' : court.sport;
  }

  IconData get _sportIcon => SportGame.match(court.sport)?.icon ?? Icons.sports;

  Color get _sportBackground =>
      SportGame.match(court.sport)?.background ?? AppColors.primarySoft;

  Color get _sportForeground =>
      SportGame.match(court.sport)?.foreground ?? AppColors.primary;

  IconData get _settingIcon =>
      court.indoor ? Icons.house_outlined : Icons.wb_sunny_outlined;

  String get _settingLabel => court.indoor ? 'Indoor' : 'Outdoor';

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.radiusLg);
    final fill = selected ? AppColors.selectedSoft : AppColors.surface;
    final border = selected ? AppColors.primary : AppColors.outline;
    final chip = Padding(
      padding: const .symmetric(horizontal: 12, vertical: 10),
      child: Row(
        mainAxisSize: .min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: _sportBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: SizedBox(
              width: 32,
              height: 32,
              child: Icon(_sportIcon, size: 18, color: _sportForeground),
            ),
          ),
          8.w,
          Text(
            _sportLabel,
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: .w800,
              fontSize: 14,
            ),
          ),
          8.w,
          Container(
            width: 1,
            height: 16,
            color: selected ? AppColors.primary : AppColors.outline,
          ),
          8.w,
          Icon(_settingIcon, size: 15, color: AppColors.textSecondary),
          4.w,
          Text(
            _settingLabel,
            style: context.textTheme.labelMedium?.copyWith(
              fontWeight: .w700,
              color: AppColors.textBody,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
    final decorated = Ink(
      decoration: BoxDecoration(
        color: fill,
        borderRadius: radius,
        border: Border.all(color: border, width: selected ? 1.5 : 1),
      ),
      child: chip,
    );
    if (onTap == null) return decorated;
    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, borderRadius: radius, child: decorated),
    );
  }
}
