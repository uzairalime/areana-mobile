import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';

class VenueOfferBadge extends StatelessWidget {
  const VenueOfferBadge({super.key, required this.label, this.compact = false});

  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = label.trim();
    if (text.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text.toUpperCase(),
        maxLines: 1,
        overflow: .ellipsis,
        style: context.textTheme.labelSmall?.copyWith(
          color: AppColors.onAccent,
          fontWeight: .w800,
          fontSize: compact ? 9 : 10,
          letterSpacing: 0.2,
        ),
      ).paddingSymmetric(horizontal: compact ? 7 : 9, vertical: compact ? 3 : 5),
    );
  }
}
