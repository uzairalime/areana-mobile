import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../model/sport_game.dart';

/// Sport name with that game's mark. Unknown sports use a generic ball.
class SportTypeBadge extends StatelessWidget {
  const SportTypeBadge({
    super.key,
    required this.sport,
    this.fontSize = 12,
    this.iconSize = 14,
    this.horizontal = 10,
    this.vertical = 6,
  });

  final String sport;
  final double fontSize;
  final double iconSize;
  final double horizontal;
  final double vertical;

  @override
  Widget build(BuildContext context) {
    final game = SportGame.match(sport);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            game?.icon ?? Icons.sports,
            size: iconSize,
            color: game?.foreground ?? AppColors.primary,
          ),
          4.w,
          Flexible(
            fit: FlexFit.loose,
            child: Text(
              sport,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.labelMedium?.copyWith(
                color: AppColors.text,
                fontSize: fontSize,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ).paddingSymmetric(horizontal: horizontal, vertical: vertical),
    );
  }
}
