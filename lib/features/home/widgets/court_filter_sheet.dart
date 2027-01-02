import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_sheet_handle.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/app_button.dart';
import '../model/court_filter.dart';
import '../model/sport_game.dart';

Future<CourtFilterDraft?> showCourtFilterSheet(
  BuildContext context, {
  CourtFilterDraft initial = const CourtFilterDraft(),
  List<SportGame> sports = const [],
}) {
  AppHaptics.light();
  return showModalBottomSheet<CourtFilterDraft>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.scrim.withValues(alpha: 0.42),
    builder: (_) => CourtFilterSheet(initial: initial, sports: sports),
  );
}

class CourtFilterSheet extends StatefulWidget {
  const CourtFilterSheet({
    super.key,
    this.initial = const CourtFilterDraft(),
    this.sports = const [],
  });

  final CourtFilterDraft initial;
  final List<SportGame> sports;

  @override
  State<CourtFilterSheet> createState() => _CourtFilterSheetState();
}

class _CourtFilterSheetState extends State<CourtFilterSheet> {
  late CourtFilterDraft _draft = widget.initial;

  void _set(CourtFilterDraft next) => setState(() => _draft = next);

  void _apply() {
    AppHaptics.medium();
    Navigator.of(context).pop(_draft);
  }

  void _clear() {
    AppHaptics.selection();
    Navigator.of(context).pop(const CourtFilterDraft());
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    const radius = BorderRadius.vertical(top: Radius.circular(28));

    final count = _draft.activeCount;
    return ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: radius,
          border: Border(
            top: BorderSide(color: AppColors.outline.withValues(alpha: 0.9)),
          ),
        ),
        child: SizedBox(
          height: height * 0.9,
          child: Column(
            children: [
              const _Handle(),
              Padding(
                padding: const .fromLTRB(20, 4, 20, 0),
                child: Row(
                  children: [
                    Text(
                      'Filters',
                      style: context.textTheme.headlineSmall?.copyWith(
                        fontSize: 24,
                        fontWeight: .w800,
                        letterSpacing: -0.4,
                      ),
                    ).expand(),
                    if (count > 0)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '$count selected',
                          style: context.textTheme.labelMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: .w800,
                          ),
                        ).paddingSymmetric(horizontal: 10, vertical: 6),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const .only(bottom: 12),
                  children: [
                    _SortSection(
                      selected: _draft.sort,
                      onSelected: (sort) => _set(_draft.copyWith(sort: sort)),
                    ),
                    _SportsSection(
                      sports: widget.sports,
                      selectedIds: _draft.sportIds,
                      onSelected: (id) => _set(_draft.toggleSport(id)),
                      onClear: _draft.sportIds.isEmpty
                          ? null
                          : () => _set(_draft.copyWith(clearSport: true)),
                    ),
                    _AmenitySection(
                      selected: _draft.amenities,
                      onSelected: (name) => _set(_draft.toggleAmenity(name)),
                      onClear: _draft.amenities.isEmpty
                          ? null
                          : () => _set(_draft.copyWith(clearAmenities: true)),
                    ),
                    _SurfaceSection(
                      selected: _draft.surface,
                      onSelected: (id) => _set(_draft.toggleSurface(id)),
                    ),
                    _BudgetSection(
                      range: _draft.priceRange,
                      onChanged: (values) =>
                          _set(_draft.withPriceRange(values)),
                      onReset: () => _set(
                        _draft.copyWith(
                          minPrice: CourtFilterPresets.priceMin,
                          maxPrice: CourtFilterPresets.priceMax,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _Footer(count: count, onApply: _apply, onClear: _clear),
            ],
          ),
        ),
      ),
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) {
    return Center(child: const AppSheetHandle(width: 44, height: 5))
        .paddingOnly(top: 12, bottom: 8);
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title, {this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .fromLTRB(20, 22, 20, 10),
      child: Row(
        children: [
          Text(
            title,
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: .w800,
              fontSize: 16,
              letterSpacing: -0.2,
            ),
          ).expand(),
          if (action != null)
            Text(
              action!,
              style: context.textTheme.labelLarge?.copyWith(
                color: AppColors.primary,
                fontWeight: .w700,
                fontSize: 13,
              ),
            ).onTap(onAction),
        ],
      ),
    );
  }
}

class _SortSection extends StatelessWidget {
  const _SortSection({required this.selected, required this.onSelected});

  final CourtSortOption selected;
  final ValueChanged<CourtSortOption> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        const _SectionLabel('Sort'),
        Padding(
          padding: const .symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in CourtFilterPresets.sortOptions)
                _FilterChip(
                  label: option.label,
                  selected: selected == option,
                  onTap: () {
                    AppHaptics.selection();
                    onSelected(option);
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SportsSection extends StatelessWidget {
  const _SportsSection({
    required this.sports,
    required this.selectedIds,
    required this.onSelected,
    this.onClear,
  });

  final List<SportGame> sports;
  final List<String> selectedIds;
  final ValueChanged<String> onSelected;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final sports = this.sports.where((sport) => !sport.isAll).toList();
    final cards = sports.isEmpty ? CourtFilterPresets.sports : sports;
    return Column(
      crossAxisAlignment: .start,
      children: [
        _SectionLabel(
          'Sports',
          action: onClear == null ? null : 'Clear',
          onAction: onClear,
        ),
        Padding(
          padding: const .fromLTRB(20, 0, 20, 10),
          child: Text(
            'Select every game you want to play',
            style: context.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
        SizedBox(
          height: 118,
          child: ListView.separated(
            scrollDirection: .horizontal,
            padding: const .symmetric(horizontal: 20),
            itemCount: cards.length,
            separatorBuilder: (_, _) => 10.w,
            itemBuilder: (context, index) {
              final sport = cards[index];
              return _SportCard(
                sport: sport,
                selected: selectedIds.contains(sport.id),
                onTap: () {
                  AppHaptics.selection();
                  onSelected(sport.id);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SportCard extends StatelessWidget {
  const _SportCard({
    required this.sport,
    required this.selected,
    required this.onTap,
  });

  final SportGame sport;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      child: Material(
        color: sport.background,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSizes.radiusLg),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            padding: const .all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              border: Border.all(
                color: selected ? sport.foreground : Colors.transparent,
                width: 2,
              ),
            ),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          sport.icon,
                          color: sport.foreground,
                          size: 22,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (selected)
                      Icon(
                        Icons.check_circle_rounded,
                        size: 18,
                        color: sport.foreground,
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  sport.label,
                  maxLines: 2,
                  overflow: .ellipsis,
                  style: context.textTheme.titleSmall?.copyWith(
                    color: sport.foreground,
                    fontWeight: .w800,
                    fontSize: 13,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AmenitySection extends StatelessWidget {
  const _AmenitySection({
    required this.selected,
    required this.onSelected,
    this.onClear,
  });

  final List<String> selected;
  final ValueChanged<String> onSelected;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        _SectionLabel(
          'Amenities',
          action: onClear == null ? null : 'Clear',
          onAction: onClear,
        ),
        Padding(
          padding: const .symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final amenity in CourtFilterPresets.amenityOptions)
                _FilterChip(
                  label: amenity.name,
                  icon: amenity.icon,
                  selected: selected.contains(amenity.name),
                  onTap: () {
                    AppHaptics.selection();
                    onSelected(amenity.name);
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SurfaceSection extends StatelessWidget {
  const _SurfaceSection({required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        const _SectionLabel('Surface'),
        Padding(
          padding: const .symmetric(horizontal: 20),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final surface in CourtFilterPresets.surfaces)
                _FilterChip(
                  label: surface.label,
                  icon: surface.icon,
                  selected: selected == surface.id,
                  onTap: () {
                    AppHaptics.selection();
                    onSelected(surface.id);
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BudgetSection extends StatelessWidget {
  const _BudgetSection({
    required this.range,
    required this.onChanged,
    required this.onReset,
  });

  final RangeValues range;
  final ValueChanged<RangeValues> onChanged;
  final VoidCallback onReset;

  bool get _isDefault =>
      range.start <= CourtFilterPresets.priceMin &&
      range.end >= CourtFilterPresets.priceMax;

  @override
  Widget build(BuildContext context) {
    final minLabel = MoneyFormat.pkr(range.start.round());
    final maxLabel = MoneyFormat.pkr(range.end.round());

    return Column(
      crossAxisAlignment: .start,
      children: [
        _SectionLabel(
          'Budget',
          action: _isDefault ? null : 'Reset',
          onAction: _isDefault
              ? null
              : () {
                  AppHaptics.selection();
                  onReset();
                },
        ),
        Padding(
          padding: const .symmetric(horizontal: 20),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              border: Border.all(color: AppColors.outline),
            ),
            child: Padding(
              padding: const .fromLTRB(16, 16, 16, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      _PricePill(label: 'Min', value: minLabel).expand(),
                      10.w,
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 16,
                        color: AppColors.textDisabled,
                      ),
                      10.w,
                      _PricePill(label: 'Max', value: maxLabel).expand(),
                    ],
                  ),
                  8.h,
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppColors.primary,
                      inactiveTrackColor: AppColors.track,
                      thumbColor: AppColors.accent,
                      overlayColor: AppColors.primary.withValues(alpha: 0.12),
                      rangeThumbShape: const RoundRangeSliderThumbShape(
                        enabledThumbRadius: 11,
                        elevation: 2,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 18,
                      ),
                      trackHeight: 4,
                      rangeTrackShape: const RoundedRectRangeSliderTrackShape(),
                      valueIndicatorColor: AppColors.primary,
                      valueIndicatorTextStyle: context.textTheme.labelMedium
                          ?.copyWith(
                            color: AppColors.onPrimary,
                            fontWeight: .w700,
                          ),
                      showValueIndicator: .never,
                    ),
                    child: RangeSlider(
                      values: RangeValues(
                        range.start.clamp(
                          CourtFilterPresets.priceMin.toDouble(),
                          CourtFilterPresets.priceMax.toDouble(),
                        ),
                        range.end.clamp(
                          CourtFilterPresets.priceMin.toDouble(),
                          CourtFilterPresets.priceMax.toDouble(),
                        ),
                      ),
                      min: CourtFilterPresets.priceMin.toDouble(),
                      max: CourtFilterPresets.priceMax.toDouble(),
                      divisions: CourtFilterPresets.priceDivisions,
                      onChanged: (values) {
                        if ((values.start - range.start).abs() >= 1 ||
                            (values.end - range.end).abs() >= 1) {
                          AppHaptics.selection();
                        }
                        onChanged(values);
                      },
                    ),
                  ),
                  Padding(
                    padding: const .symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        Text(
                          MoneyFormat.pkr(CourtFilterPresets.priceMin),
                          style: context.textTheme.labelSmall?.copyWith(
                            color: AppColors.textDisabled,
                            fontWeight: .w600,
                          ),
                        ).expand(),
                        Text(
                          MoneyFormat.pkr(CourtFilterPresets.priceMax),
                          style: context.textTheme.labelSmall?.copyWith(
                            color: AppColors.textDisabled,
                            fontWeight: .w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  8.h,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PricePill extends StatelessWidget {
  const _PricePill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              label,
              style: context.textTheme.labelSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: .w700,
                letterSpacing: 0.3,
              ),
            ),
            4.h,
            Text(
              value,
              maxLines: 1,
              overflow: .ellipsis,
              style: context.textTheme.titleSmall?.copyWith(
                color: AppColors.primary,
                fontWeight: .w800,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.onPrimary : AppColors.text;

    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.outline,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const .symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: .min,
            children: [
              if (icon != null) ...[Icon(icon, size: 16, color: fg), 6.w],
              Text(
                label,
                maxLines: 1,
                overflow: .ellipsis,
                style: context.textTheme.labelLarge?.copyWith(
                  color: fg,
                  fontWeight: selected ? .w700 : .w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.count,
    required this.onApply,
    required this.onClear,
  });

  final int count;
  final VoidCallback onApply;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const .fromLTRB(20, 8, 20, 0),
        child: Column(
          mainAxisSize: .min,
          children: [
            AppButton(
              label: count == 0 ? 'Show courts' : 'Show courts ($count)',
              showArrow: false,
              onPressed: onApply,
            ),
            TextButton(
              onPressed: onClear,
              style: TextButton.styleFrom(
                visualDensity: .compact,
                tapTargetSize: .shrinkWrap,
                minimumSize: Size.zero,
                padding: const .symmetric(horizontal: 12, vertical: 8),
              ),
              child: Text(
                'Clear All',
                style: context.textTheme.labelLarge?.copyWith(
                  color: AppColors.textBody,
                  fontWeight: .w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
