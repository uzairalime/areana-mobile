import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../model/court_filter.dart';
import '../model/sport_game.dart';

/// Icon and label shared by sport types and amenities.
class VenueMetaChip extends StatelessWidget {
  const VenueMetaChip({super.key, required this.label, required this.icon});

  final String label;
  final IconData icon;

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
          Icon(icon, size: 16, color: AppColors.primary),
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

/// Sport types for a venue. Shown once, above the title.
class SportTypeChips extends StatelessWidget {
  const SportTypeChips({super.key, required this.sports});

  final List<String> sports;

  @override
  Widget build(BuildContext context) {
    final labels = <String>[];
    for (final sport in sports) {
      final trimmed = sport.trim();
      if (trimmed.isEmpty) continue;
      final exists = labels.any(
        (item) => item.toLowerCase() == trimmed.toLowerCase(),
      );
      if (!exists) labels.add(trimmed);
    }
    if (labels.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final label in labels)
          VenueMetaChip(
            label: SportGame.match(label)?.label ?? label,
            icon: SportGame.match(label)?.icon ?? Icons.sports,
          ),
      ],
    );
  }
}

/// Icon and label for one venue amenity. Unknown names keep a plain check.
class AmenityChip extends StatelessWidget {
  const AmenityChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return VenueMetaChip(
      label: label,
      icon: CourtFilterPresets.iconForAmenity(label),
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
          children: [for (final label in labels) AmenityChip(label: label)],
        ),
      ],
    );
  }
}
