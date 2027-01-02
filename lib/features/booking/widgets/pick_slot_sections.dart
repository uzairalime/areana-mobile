import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/consts/app_icons.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/utils/pkt_clock.dart';
import '../../../core/utils/venue_share.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/custom_image_carousel.dart';
import '../../../core/utils/app_haptics.dart';
import '../../home/model/areana_models.dart';
import '../../home/model/venue.dart';
import '../../home/model/venue_about.dart';
import '../../home/widgets/amenity_chips.dart';
import '../../home/widgets/venue_court_card.dart';
import '../../home/widgets/venue_detail_shimmer.dart';
import '../../profile/cubit/profile_cubit.dart';
import '../../profile/cubit/profile_state.dart';
import '../../profile/venue_favorite.dart';
import '../cubit/booking_cubit.dart';
import 'bookable_date_picker.dart';
import '../cubit/booking_state.dart';
import 'court_hero_canvas.dart';

/// Pick-slot sections, extracted from the screen so the screen file
/// stays under 500 lines. Courts, sports, and the date window come
/// from one venue detail. Slots come only from
/// `GET /courts/:id/availability`.
/// Same photo height and chrome as the venue detail carousel.
class PickSlotHeroHeader extends StatefulWidget {
  const PickSlotHeroHeader({
    super.key,
    required this.venue,
    required this.onBack,
  });

  final Venue venue;
  final VoidCallback onBack;

  @override
  State<PickSlotHeroHeader> createState() => _PickSlotHeroHeaderState();
}

class _PickSlotHeroHeaderState extends State<PickSlotHeroHeader> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfileCubit>().ensureSavedVenueIds();
    });
  }

  Future<void> _share() {
    final venue = widget.venue;
    return shareVenue(
      context,
      name: venue.name,
      location: venue.location,
      venueId: venue.id,
      slug: venue.slug,
    );
  }

  @override
  Widget build(BuildContext context) {
    final venue = widget.venue;
    final location = venue.location.trim();
    final mediaHeight = venueCarouselHeight(context);
    return CustomImageCarousel(
      urls: venue.imageUrls,
      videoUrls: venue.videoUrls,
      height: mediaHeight,
      showActions: true,
      heroTagPrefix: 'venue-${venue.id}',
      onBack: widget.onBack,
      topRight: BlocBuilder<ProfileCubit, ProfileState>(
        buildWhen: (previous, current) =>
            previous.isVenueSaved(venue.id) != current.isVenueSaved(venue.id) ||
            previous.isFavoriteBusy(venue.id) !=
                current.isFavoriteBusy(venue.id),
        builder: (context, profile) {
          final saved = profile.isVenueSaved(venue.id);
          final busy = profile.isFavoriteBusy(venue.id);
          return Row(
            mainAxisSize: .min,
            children: [
              _HeroIconButton(
                icon: saved
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: saved ? AppColors.error : Colors.white,
                tooltip: saved ? 'Saved' : 'Save',
                onTap: busy
                    ? null
                    : () => onVenueFavoriteTap(context, venue.id),
              ),
              8.w,
              _HeroIconButton(
                icon: AppIcons.share,
                tooltip: 'Share',
                onTap: _share,
              ),
            ],
          );
        },
      ),
      bottomLeft: location.isEmpty ? null : _ImageLocation(label: location),
      fallback: CourtHeroCanvas(
        color: venue.heroColor,
        height: mediaHeight,
        showGradient: false,
      ),
    );
  }
}

class _HeroIconButton extends StatelessWidget {
  const _HeroIconButton({
    required this.icon,
    required this.tooltip,
    this.onTap,
    this.color = Colors.white,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child:
          DecoratedBox(
            decoration: const BoxDecoration(
              color: Colors.black45,
              shape: .circle,
            ),
            child: Padding(
              padding: const .all(10),
              child: Icon(icon, color: color, size: 20),
            ),
          ).onTap(
            onTap == null
                ? null
                : () {
                    AppHaptics.selection();
                    onTap!();
                  },
          ),
    );
  }
}

class _ImageLocation extends StatelessWidget {
  const _ImageLocation({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.location_on_rounded, size: 14, color: Colors.white),
          4.w,
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: .ellipsis,
              style: context.textTheme.labelMedium?.copyWith(
                color: Colors.white,
                fontWeight: .w700,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ).paddingSymmetric(horizontal: 10, vertical: 6),
    );
  }
}

class PickSlotVenueIntro extends StatelessWidget {
  const PickSlotVenueIntro({super.key, required this.state});

  final BookingState state;

  @override
  Widget build(BuildContext context) {
    final venue = state.venue!;
    final sports = _sports(state);
    return Column(
      crossAxisAlignment: .start,
      children: [
        if (sports.isNotEmpty) ...[SportTypeChips(sports: sports), 12.h],
        Text(
          venue.name,
          style: context.textTheme.headlineMedium?.copyWith(
            fontSize: 26,
            fontWeight: .w800,
            height: 1.15,
            letterSpacing: -0.5,
          ),
        ),
      ],
    );
  }
}

List<String> _sports(BookingState state) {
  final venue = state.venue;
  return venueSportLabels(
    sport: venue?.sport ?? '',
    sports: state.sports,
    courts: state.courts,
  );
}

class PickSlotCourtPicker extends StatelessWidget {
  const PickSlotCourtPicker({super.key, required this.state});

  final BookingState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookingCubit>();
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          state.isEditing ? 'Court' : 'Choose court',
          style: context.textTheme.titleMedium?.copyWith(
            fontSize: 17,
            fontWeight: .w800,
          ),
        ),
        10.h,
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final court in state.courts)
              VenueCourtCard(
                court: court,
                selected: court.id == state.selectedCourtId,
                onTap: state.isEditing
                    ? null
                    : () => cubit.selectCourt(court.id),
              ),
          ],
        ),
      ],
    );
  }
}

class PickSlotDatePicker extends StatefulWidget {
  const PickSlotDatePicker({super.key, required this.state});

  final BookingState state;

  @override
  State<PickSlotDatePicker> createState() => _PickSlotDatePickerState();
}

class _PickSlotDatePickerState extends State<PickSlotDatePicker> {
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const _chipGap = 8.0;
  static const _chipHeight = 76.0;

  /// Four full dates plus a peek of the next one, so the row reads as scrollable.
  static const _visibleChips = 4.4;

  final _scroll = ScrollController();
  var _canScrollMore = true;

  double _widthFor(double maxWidth) {
    final width = (maxWidth - _chipGap * 4) / _visibleChips;
    return width.clamp(60.0, 78.0);
  }

  List<DateTime> get _days => widget.state.dates;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_syncScrollCue);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scrollToSelected(animate: false);
      _syncScrollCue();
    });
  }

  @override
  void didUpdateWidget(covariant PickSlotDatePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.selectedDate != widget.state.selectedDate ||
        oldWidget.state.maxAdvanceDays != widget.state.maxAdvanceDays) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _scrollToSelected();
        _syncScrollCue();
      });
    }
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_syncScrollCue)
      ..dispose();
    super.dispose();
  }

  String _chipWeekday(DateTime date) {
    final today = PktClock.today();
    if (date.year == today.year &&
        date.month == today.month &&
        date.day == today.day) {
      return 'Today';
    }
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    if (date.year == tomorrow.year &&
        date.month == tomorrow.month &&
        date.day == tomorrow.day) {
      return 'Tmrw';
    }
    return _weekdays[date.weekday - 1];
  }

  void _syncScrollCue() {
    if (!_scroll.hasClients) return;
    final more =
        _scroll.position.maxScrollExtent > 0 &&
        _scroll.position.pixels < _scroll.position.maxScrollExtent - 4;
    if (more != _canScrollMore && mounted) {
      setState(() => _canScrollMore = more);
    }
  }

  void _scrollToSelected({bool animate = true}) {
    if (!_scroll.hasClients) return;
    final days = _days;
    final index = days.indexWhere(
      (date) => formatDate(date) == widget.state.selectedDate,
    );
    if (index < 0) return;
    final chipWidth = _widthFor(_scroll.position.viewportDimension);
    final target = (index * (chipWidth + _chipGap)).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    if (animate) {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      );
    } else {
      _scroll.jumpTo(target);
    }
  }

  Future<void> _pickCustom() async {
    final days = _days;
    if (days.isEmpty) return;
    final selected = parseBookingDate(widget.state.selectedDate);
    final initial =
        selected != null &&
            !selected.isBefore(days.first) &&
            !selected.isAfter(days.last)
        ? selected
        : days.first;
    final picked = await showBookableDatePicker(
      context,
      days: days,
      initialDate: initial,
    );
    if (picked == null || !mounted) return;
    await context.read<BookingCubit>().selectDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookingCubit>();
    final days = _days;
    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Text(
              'Pick a date',
              style: context.textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: .w800,
              ),
            ),
            const Spacer(),
            _CustomDateButton(onTap: _pickCustom),
          ],
        ),
        10.h,
        LayoutBuilder(
          builder: (context, constraints) {
            final chipWidth = _widthFor(constraints.maxWidth);
            return SizedBox(
              height: _chipHeight,
              child: Stack(
                children: [
                  ListView.separated(
                    controller: _scroll,
                    scrollDirection: .horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: days.length,
                    separatorBuilder: (_, _) => _chipGap.w,
                    itemBuilder: (context, index) {
                      final date = days[index];
                      final selected =
                          formatDate(date) == widget.state.selectedDate;
                      return _DateCell(
                        width: chipWidth,
                        selected: selected,
                        weekday: _chipWeekday(date),
                        day: '${date.day}',
                        month: _months[date.month - 1],
                        onTap: () => cubit.selectDate(date),
                      );
                    },
                  ),
                  if (_canScrollMore) const _DateScrollCue(),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Right-edge fade so the date row reads as a horizontal scroller.
class _DateScrollCue extends StatelessWidget {
  const _DateScrollCue();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: .centerRight,
        child: SizedBox(
          width: 36,
          height: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.background.withValues(alpha: 0),
                  AppColors.background,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomDateButton extends StatelessWidget {
  const _CustomDateButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primarySoft,
      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        child: Row(
          mainAxisSize: .min,
          children: [
            const Icon(
              Icons.calendar_month_rounded,
              size: 16,
              color: AppColors.primary,
            ),
            6.w,
            Text(
              'Custom',
              style: context.textTheme.labelMedium?.copyWith(
                color: AppColors.primary,
                fontWeight: .w700,
                fontSize: 13,
              ),
            ),
          ],
        ).paddingSymmetric(horizontal: 12, vertical: 8),
      ),
    );
  }
}

class _DateCell extends StatelessWidget {
  const _DateCell({
    required this.width,
    required this.selected,
    required this.weekday,
    required this.day,
    required this.month,
    required this.onTap,
  });

  final double width;
  final bool selected;
  final String weekday;
  final String day;
  final String month;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: width,
          height: 76,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.outline,
            ),
          ),
          child: Column(
            mainAxisAlignment: .center,
            children: [
              Text(
                weekday,
                style: context.textTheme.labelMedium?.copyWith(
                  color: selected ? AppColors.accent : AppColors.textSecondary,
                  fontWeight: .w700,
                  fontSize: 12,
                ),
              ),
              2.h,
              Text(
                day,
                style: context.textTheme.titleLarge?.copyWith(
                  color: selected ? AppColors.onPrimary : AppColors.text,
                  fontWeight: .w800,
                  fontSize: 22,
                ),
              ),
              Text(
                month,
                style: context.textTheme.labelSmall?.copyWith(
                  color: selected
                      ? AppColors.onPrimary.withValues(alpha: 0.8)
                      : AppColors.textSecondary,
                  fontWeight: .w600,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PickSlotGrid extends StatelessWidget {
  const PickSlotGrid({super.key, required this.state});

  final BookingState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookingCubit>();
    return Column(
      crossAxisAlignment: .start,
      children: [
        Row(
          children: [
            Text(
              'Available slots',
              style: context.textTheme.titleMedium?.copyWith(
                fontSize: 17,
                fontWeight: .w800,
              ),
            ).expand(),
            const _LegendDot(color: AppColors.surface, label: 'Open'),
            8.w,
            const _LegendDot(color: AppColors.primary, label: 'Yours'),
            8.w,
            const _LegendDot(color: AppColors.track, label: 'Booked'),
          ],
        ),
        10.h,
        if (state.slots.any((slot) => (slot.offerTitle ?? '').isNotEmpty)) ...[
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const .all(12),
              child: Text(
                '${state.slots.firstWhere((slot) => (slot.offerTitle ?? '').isNotEmpty).offerTitle} is applied automatically. Peak and normal hours can differ.',
                style: context.textTheme.bodySmall?.copyWith(
                  color: AppColors.textBody,
                  fontWeight: .w600,
                ),
              ),
            ),
          ),
          10.h,
        ],
        if (state.slotsStatus.isLoading)
          const SlotGridShimmer()
        else if (state.slotsStatus.isError)
          Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                state.errorMessage.isEmpty
                    ? 'Could not load slots for this date.'
                    : state.errorMessage,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              8.h,
              TextButton(
                onPressed: cubit.reloadAvailability,
                child: const Text('Retry'),
              ),
            ],
          )
        else if (state.slots.isEmpty)
          Text(
            'No slots for this court and date.',
            style: context.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.slots.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              // Time plus price, four to a row.
              mainAxisExtent: 64,
            ),
            itemBuilder: (context, index) {
              final slot = state.slots[index];
              final selected = state.isSlotInSelection(slot.startMinutes);
              return _SlotTile(
                slot: slot,
                selected: selected,
                onTap: () => cubit.selectSlot(slot.startMinutes),
              );
            },
          ),
        if (!state.isEditing &&
            state.selectedStartMinutes != null &&
            state.maxConsecutiveSlots > 1) ...[
          16.h,
          PickSlotDuration(state: state),
        ],
      ],
    );
  }
}

/// Consecutive hours from the picked start, matching user-web duration chips.
class PickSlotDuration extends StatelessWidget {
  const PickSlotDuration({super.key, required this.state});

  final BookingState state;

  @override
  Widget build(BuildContext context) {
    final minutes = state.selectedCourt?.slotMinutes ?? 60;
    final maxCount = state.maxConsecutiveSlots;
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          'Duration',
          style: context.textTheme.titleMedium?.copyWith(
            fontSize: 17,
            fontWeight: .w800,
          ),
        ),
        10.h,
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var n = 1; n <= maxCount; n++)
              _DurationChip(
                label: '$n × $minutes min',
                selected: state.slotCount == n,
                onTap: () => context.read<BookingCubit>().selectSlotCount(n),
              ),
          ],
        ),
      ],
    );
  }
}

class _DurationChip extends StatelessWidget {
  const _DurationChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const .symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.outline,
            ),
          ),
          child: Text(
            label,
            style: context.textTheme.labelLarge?.copyWith(
              color: selected ? AppColors.onPrimary : AppColors.text,
              fontWeight: .w700,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            shape: .circle,
            border: Border.all(color: AppColors.outline),
          ),
          child: const SizedBox(width: 8, height: 8),
        ),
        4.w,
        Text(
          label,
          style: context.textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.slot,
    required this.selected,
    required this.onTap,
  });

  final AvailabilitySlot slot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final booked = !slot.available;
    final bg = selected
        ? AppColors.primary
        : booked
        ? AppColors.track
        : AppColors.surface;
    final border = selected
        ? AppColors.primary
        : booked
        ? AppColors.track
        : AppColors.outline;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
      child: InkWell(
        onTap: booked ? null : onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const .symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            border: Border.all(color: border, width: selected ? 2 : 1),
          ),
          child: Center(
            child: FittedBox(
              fit: .scaleDown,
              child: Column(
                mainAxisSize: .min,
                children: [
                  Text(
                    slot.startClockLabel,
                    style: context.textTheme.titleSmall?.copyWith(
                      color: selected
                          ? AppColors.onPrimary
                          : booked
                          ? AppColors.textSecondary
                          : AppColors.text,
                      fontWeight: .w800,
                      fontSize: 13,
                      decoration: booked ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (booked)
                    Text(
                      slot.unavailableLabel,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: .w600,
                        fontSize: 10,
                      ),
                    )
                  else ...[
                    if (slot.originalPrice != null &&
                        slot.originalPrice! > slot.price)
                      Text(
                        MoneyFormat.pkr(slot.originalPrice!),
                        style: context.textTheme.labelSmall?.copyWith(
                          color: selected
                              ? AppColors.onPrimary.withValues(alpha: 0.75)
                              : AppColors.textSecondary,
                          decoration: TextDecoration.lineThrough,
                          fontSize: 10,
                        ),
                      ),
                    Text(
                      MoneyFormat.pkr(slot.price),
                      style: context.textTheme.labelSmall?.copyWith(
                        color: selected ? AppColors.onPrimary : AppColors.text,
                        fontWeight: .w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
