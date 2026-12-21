import 'package:material_ui/material_ui.dart';

import '../consts/app_colors.dart';
import '../consts/app_sizes.dart';

/// Surface card shared by venue, booking, and checkout screens.
/// Padding, radius, and the gap between stacked cards stay in one place.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.selected = false,
    this.padding = const EdgeInsets.all(AppSizes.spaceMd),
    this.color,
    this.borderColor,
  });

  /// Space between two stacked cards.
  static const double gap = 12;

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSizes.radiusLg);
    final fill =
        color ?? (selected ? AppColors.selectedSoft : AppColors.surface);
    final border =
        borderColor ?? (selected ? AppColors.primary : AppColors.outline);
    final width = selected ? 1.5 : 1.0;
    final content = Padding(padding: padding, child: child);
    if (onTap == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          border: Border.all(color: border, width: width),
        ),
        child: content,
      );
    }
    return Material(
      color: fill,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: border, width: width),
          ),
          child: content,
        ),
      ),
    );
  }
}
