import 'package:material_ui/material_ui.dart';

import '../consts/app_colors.dart';
import '../consts/app_sizes.dart';
import '../utils/app_haptics.dart';

/// Filter control with a count badge when a sheet selection is active.
class FilterIconButton extends StatelessWidget {
  const FilterIconButton({
    super.key,
    required this.onTap,
    this.count = 0,
    this.size = AppSizes.searchHeight,
    this.circular = false,
  });

  final VoidCallback onTap;
  final int count;
  final double size;
  final bool circular;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(circular ? size : AppSizes.radiusMd);
    final label = count > 0 ? 'Filters, $count applied' : 'Filters';
    return Semantics(
      button: true,
      label: label,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: AppColors.primary,
              borderRadius: radius,
              child: InkWell(
                onTap: () {
                  AppHaptics.selection();
                  onTap();
                },
                borderRadius: radius,
                child: const Center(
                  child: Icon(
                    Icons.tune_rounded,
                    color: AppColors.accent,
                    size: 22,
                  ),
                ),
              ),
            ),
            if (count > 0)
              Positioned(
                top: -4,
                right: -4,
                child: _FilterCountBadge(count: count),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterCountBadge extends StatelessWidget {
  const _FilterCountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final label = count > 9 ? '9+' : '$count';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.accent,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.background, width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
