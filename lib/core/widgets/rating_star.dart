import 'package:material_ui/material_ui.dart';

import '../consts/app_colors.dart';

/// The one rating mark used anywhere a score is shown or chosen.
class RatingStar extends StatelessWidget {
  const RatingStar({super.key, this.size = 16, this.filled = true});

  final double size;
  final bool filled;

  static const IconData icon = Icons.star_rounded;
  static const IconData iconEmpty = Icons.star_outline_rounded;

  @override
  Widget build(BuildContext context) {
    return Icon(
      filled ? icon : iconEmpty,
      size: size,
      color: filled ? AppColors.rating : AppColors.border,
    );
  }
}
