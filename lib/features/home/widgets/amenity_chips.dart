import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../model/court_filter.dart';

/// Icon and label for one venue amenity. Unknown names keep a plain check.
class AmenityChip extends StatelessWidget {
  const AmenityChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Icon(
            CourtFilterPresets.iconForAmenity(label),
            size: 16,
            color: AppColors.primary,
          ),
          6.w,
          Text(
            label,
            style: context.textTheme.labelMedium?.copyWith(
              color: AppColors.primary,
              fontWeight: .w700,
              fontSize: 13,
            ),
          ),
        ],
      ).paddingSymmetric(horizontal: 12, vertical: 8),
    );
  }
}

/// Amenities block. Renders nothing when [amenities] is empty.
class AmenitySection extends StatelessWidget {
  const AmenitySection({super.key, required this.amenities});

  final List<String> amenities;

  @override
  Widget build(BuildContext context) {
    final labels = <String>[
      for (final item in amenities)
        if (item.trim().isNotEmpty) item.trim(),
    ];
    if (labels.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          'Amenities',
          style: context.textTheme.titleMedium?.copyWith(fontWeight: .w800),
        ),
        10.h,
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final label in labels) AmenityChip(label: label),
          ],
        ),
      ],
    );
  }
}
