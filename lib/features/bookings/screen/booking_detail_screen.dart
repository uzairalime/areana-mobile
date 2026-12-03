import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/services/locator.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/consts/app_strings.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/custom_image_carousel.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/venue_navigation.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_error_dialog.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/venue_map_view.dart';
import '../../booking/widgets/court_hero_canvas.dart';
import '../../conversations/conversation_navigation.dart';
import '../../home/cubit/home_repository.dart';
import '../../home/model/areana_models.dart';
import '../../home/model/venue.dart';
import '../../home/model/venue_about.dart';
import '../../home/widgets/venue_detail_sections.dart';
import '../../home/widgets/venue_rating_line.dart';
import '../../booking/cubit/booking_state.dart';
import '../cubit/booking_venue_cubit.dart';
import '../cubit/bookings_cubit.dart';
import '../cubit/bookings_state.dart';
import '../model/user_booking.dart';
import '../widgets/booking_cancel_dialog.dart';
import '../widgets/booking_status_chip.dart';

/// Opens one booking from a push or inbox tap.
///
/// The route id is enough: when the notification did not pass the
/// booking object, it is loaded before the screen is shown.
class BookingDetailEntry extends StatefulWidget {
  const BookingDetailEntry({
    super.key,
    required this.bookingId,
    this.booking,
  });

  final String bookingId;
  final UserBooking? booking;

  @override
  State<BookingDetailEntry> createState() => _BookingDetailEntryState();
}

class _BookingDetailEntryState extends State<BookingDetailEntry> {
  late final Future<UserBooking?> _booking;

  @override
  void initState() {
    super.initState();
    final known = widget.booking;
    _booking = known != null
        ? Future<UserBooking?>.value(known)
        : context.read<BookingsCubit>().bookingFor(widget.bookingId);
  }

  @override
  Widget build(BuildContext context) {
    final known = widget.booking;
    if (known != null) return _screen(known);
    return FutureBuilder<UserBooking?>(
      future: _booking,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final booking = snapshot.data;
        if (booking == null) {
          return const Scaffold(
            body: Center(child: Text('Booking not found')),
          );
        }
        return _screen(booking);
      },
    );
  }

  Widget _screen(UserBooking booking) {
    return BlocProvider(
      create: (_) => BookingVenueCubit(
        getIt<HomeRepository>(),
        booking.venueId,
      ),
      child: BookingDetailScreen(booking: booking),
    );
  }
}

class BookingDetailScreen extends StatelessWidget {
  const BookingDetailScreen({super.key, required this.booking});

  final UserBooking booking;

  static UserBooking? resolve(GoRouterState state) {
    final extra = state.extra;
    if (extra is UserBooking) return extra;
    return null;
  }

  Future<void> _update(BuildContext context, UserBooking booking) async {
    AppHaptics.medium();
    final start = booking.startMinutes;
    VenueNavigation.openBookSlot(
      context,
      booking.toVenue(),
      preselectedCourtId: booking.courtId.isEmpty ? null : booking.courtId,
      edit: start == null
          ? null
          : BookingEdit(
              bookingId: booking.id,
              date: booking.calendarDate,
              startMinutes: start,
              durationMinutes: booking.durationMinutes,
            ),
    );
  }

  Future<void> _cancel(BuildContext context, UserBooking booking) async {
    final confirmed = await showBookingCancelDialog(context, booking: booking);
    if (!confirmed || !context.mounted) return;

    AppLoader.instance.show(
      context,
      title: 'Cancelling booking',
      text: AppStrings.pleaseWait,
    );
    var ok = false;
    try {
      ok = await context.read<BookingsCubit>().cancelBooking(booking.id);
    } finally {
      AppLoader.instance.hide();
    }
    if (!context.mounted) return;

    if (ok) {
      _toast(context, '${booking.code} cancelled');
      _leave(context);
      return;
    }

    final message = context.read<BookingsCubit>().state.errorMessage;
    await showAppErrorDialog(
      context,
      title: 'Could not cancel',
      message: message.isEmpty ? 'Could not cancel booking' : message,
    );
  }

  void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _leave(BuildContext context) {
    AppHaptics.selection();
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.bookings);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BookingsCubit, BookingsState>(
      buildWhen: (previous, current) =>
          previous.bookings != current.bookings ||
          previous.managingBookingId != current.managingBookingId,
      builder: (context, state) {
        final live = state.bookingById(booking.id) ?? booking;
        return BlocBuilder<BookingVenueCubit, BookingVenueState>(
          builder: (context, venueState) {
            final detail = venueState.detail;
            final place = _place(live, detail);
            final shown = _mapVenue(live, detail);
            final about = detail == null
                ? ''
                : venueAboutText(
                    name: detail.venue.name.isEmpty
                        ? live.venueName
                        : detail.venue.name,
                    location: place,
                    sport: live.sport,
                    amenities: detail.venue.amenities,
                    courts: detail.courts,
                  );
            final booked = _bookedCourt(live, detail);

            return Scaffold(
              backgroundColor: AppColors.background,
              body: Column(
                children: [
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: _Hero(
                            booking: live,
                            imageUrls: _imageUrls(live, detail),
                            videoUrls: detail?.venue.videos ?? const [],
                            location: place,
                            onBack: () => _leave(context),
                          ),
                        ),
                        SliverPadding(
                          padding: const .fromLTRB(20, 18, 20, 28),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              Row(
                                children: [
                                  Text(
                                    live.code,
                                    style: context.textTheme.titleSmall
                                        ?.copyWith(
                                          fontWeight: .w800,
                                          color: AppColors.textSecondary,
                                        ),
                                  ).expand(),
                                  BookingStatusChip(status: live.status),
                                ],
                              ),
                              10.h,
                              Text(
                                live.venueName,
                                style: context.textTheme.headlineMedium
                                    ?.copyWith(
                                      fontSize: 26,
                                      fontWeight: .w800,
                                      height: 1.15,
                                      letterSpacing: -0.4,
                                    ),
                              ),
                              if (about.isNotEmpty) ...[
                                12.h,
                                Text(
                                  about,
                                  style: context.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textBody,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                              12.h,
                              _FactChips(booking: live, detail: detail),
                              if (detail != null &&
                                  detail.venue.rating > 0) ...[
                                12.h,
                                VenueRatingLine(
                                  rating: detail.venue.rating,
                                  reviewCount: detail.venue.ratingCount,
                                ),
                              ],
                              AppSizes.spaceLg.h,
                              Text(
                                'Booking details',
                                style: context.textTheme.titleMedium?.copyWith(
                                  fontWeight: .w800,
                                ),
                              ),
                              12.h,
                              _InfoCard(
                                rows: [
                                  ('Date', live.displayDate),
                                  ('Time', live.timeLabel),
                                  ('Court', live.courtLabel),
                                  if (booked != null &&
                                      booked.specLine.trim().isNotEmpty)
                                    ('Court type', booked.specLine),
                                  ('Duration', live.durationLabel),
                                  ('Amount', MoneyFormat.pkr(live.amountDue)),
                                  (
                                    'Payment',
                                    live.payAtGround
                                        ? 'Pay at ground'
                                        : 'Paid online',
                                  ),
                                  if ((detail?.venue.phone?.trim() ?? '')
                                      .isNotEmpty)
                                    ('Phone', detail!.venue.phone!.trim()),
                                ],
                              ),
                              if (detail != null &&
                                  detail.venue.amenities.isNotEmpty) ...[
                                AppSizes.spaceLg.h,
                                Text(
                                  'Amenities',
                                  style: context.textTheme.titleMedium
                                      ?.copyWith(fontWeight: .w800),
                                ),
                                10.h,
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final amenity
                                        in detail.venue.amenities)
                                      _AmenityChip(label: amenity),
                                  ],
                                ),
                              ],
                              if (shown.hasCoordinates) ...[
                                AppSizes.spaceLg.h,
                                VenueMapCard(
                                  title: 'Location',
                                  subtitle: place,
                                  venues: [shown],
                                  height: 190,
                                ),
                              ],
                              AppSizes.spaceLg.h,
                              const RefundPolicySection(),
                            ]),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _BottomBar(
                    booking: live,
                    enabled: !state.isManaging(live.id),
                    onChat: () {
                      AppHaptics.selection();
                      ConversationNavigation.openArenaChat(
                        context,
                        venueId: live.venueId,
                        bookingId: live.id,
                      );
                    },
                    onUpdate: () => _update(context, live),
                    onCancel: () => _cancel(context, live),
                  ),
                ],
              ),
            ).annotatedRegion(.dark);
          },
        );
      },
    );
  }
}

List<String> _imageUrls(UserBooking booking, AreanaVenueDetail? detail) {
  final live = detail?.venue.images ?? const <String>[];
  if (live.isNotEmpty) return live;
  if (booking.imageUrl.isEmpty) return const [];
  return [booking.imageUrl];
}

String _place(UserBooking booking, AreanaVenueDetail? detail) {
  final live = detail?.venue.location.trim() ?? '';
  if (live.isNotEmpty) return live;
  return booking.location;
}

Venue _mapVenue(UserBooking booking, AreanaVenueDetail? detail) {
  final live = detail?.venue.toVenue();
  if (live != null && live.hasCoordinates) {
    return live;
  }
  return booking.toVenue();
}

AreanaCourt? _bookedCourt(UserBooking booking, AreanaVenueDetail? detail) {
  if (booking.courtId.isEmpty) return null;
  for (final court in detail?.courts ?? const <AreanaCourt>[]) {
    if (court.id == booking.courtId) return court;
  }
  return null;
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.booking,
    required this.imageUrls,
    required this.videoUrls,
    required this.location,
    required this.onBack,
  });

  final UserBooking booking;
  final List<String> imageUrls;
  final List<String> videoUrls;
  final String location;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return CustomImageCarousel(
      urls: imageUrls,
      videoUrls: videoUrls,
      height: 300,
      showActions: true,
      heroTagPrefix: 'booking-${booking.id}',
      onBack: onBack,
      bottomLeft: location.trim().isEmpty
          ? null
          : _ImageLocation(label: location),
      fallback: CourtHeroCanvas(
        color: booking.heroColor,
        height: 300,
        showGradient: true,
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

class _FactChips extends StatelessWidget {
  const _FactChips({required this.booking, required this.detail});

  final UserBooking booking;
  final AreanaVenueDetail? detail;

  @override
  Widget build(BuildContext context) {
    final sports = <String>[];
    void add(String value) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return;
      final exists = sports.any(
        (item) => item.toLowerCase() == trimmed.toLowerCase(),
      );
      if (!exists) sports.add(trimmed);
    }

    for (final sport in detail?.venue.sports ?? const <String>[]) {
      add(sport);
    }
    add(booking.sport);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final sport in sports)
          _Chip(
            label: sport,
            background: AppColors.primarySoft,
            foreground: AppColors.primary,
          ),
        _Chip(
          label: booking.payAtGround ? 'Pay at ground' : 'Paid online',
          background: AppColors.accentSoft,
          foreground: AppColors.payBadgeText,
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Text(
        label,
        style: context.textTheme.labelMedium?.copyWith(
          color: foreground,
          fontWeight: .w800,
          fontSize: 12,
        ),
      ).paddingSymmetric(horizontal: 10, vertical: 5),
    );
  }
}

class _AmenityChip extends StatelessWidget {
  const _AmenityChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: AppColors.outline),
      ),
      child: Text(
        label,
        style: context.textTheme.labelMedium?.copyWith(
          fontWeight: .w600,
          fontSize: 12,
        ),
      ).paddingSymmetric(horizontal: 12, vertical: 8),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.booking,
    required this.enabled,
    required this.onChat,
    required this.onUpdate,
    required this.onCancel,
  });

  final UserBooking booking;
  final bool enabled;
  final VoidCallback onChat;
  final VoidCallback onUpdate;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final actions = <_ManageAction>[
      _ManageAction(
        icon: Icons.chat_bubble_outline_rounded,
        label: 'Chat',
        onTap: enabled ? onChat : null,
      ),
      if (booking.canModify)
        _ManageAction(
          icon: Icons.close_rounded,
          label: 'Cancel',
          foreground: AppColors.error,
          onTap: enabled ? onCancel : null,
        ),
    ];

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.outline)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0F0D1B14),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const .fromLTRB(20, 10, 20, 12),
          child: Column(
            mainAxisSize: .min,
            children: [
              _ManageRow(actions: actions),
              if (booking.canModify) ...[
                10.h,
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: .start,
                      mainAxisSize: .min,
                      children: [
                        Text(
                          MoneyFormat.pkr(booking.amountDue),
                          style: context.textTheme.titleLarge?.copyWith(
                            fontSize: 22,
                            fontWeight: .w800,
                          ),
                        ),
                        Text(
                          booking.payAtGround ? 'Pay at ground' : 'Paid online',
                          style: context.textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 148,
                      height: 48,
                      child: AppButton(
                        label: 'Update slot',
                        showArrow: false,
                        onPressed: enabled ? onUpdate : null,
                        minimumSize: const Size(148, 48),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ManageAction {
  const _ManageAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.foreground = AppColors.text,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color foreground;
}

class _ManageRow extends StatelessWidget {
  const _ManageRow({required this.actions});

  final List<_ManageAction> actions;

  @override
  Widget build(BuildContext context) {
    if (actions.length == 1) {
      return Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(width: 148, child: _ManageTile(action: actions.first)),
      );
    }
    return Row(
      children: [
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) 8.w,
          Expanded(child: _ManageTile(action: actions[i])),
        ],
      ],
    );
  }
}

class _ManageTile extends StatelessWidget {
  const _ManageTile({required this.action});

  final _ManageAction action;

  @override
  Widget build(BuildContext context) {
    final border = action.foreground == AppColors.error
        ? AppColors.error.withValues(alpha: 0.45)
        : AppColors.outline;
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: action.onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisAlignment: .center,
            children: [
              Icon(action.icon, size: 16, color: action.foreground),
              4.w,
              Flexible(
                child: Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelMedium?.copyWith(
                    color: action.foreground,
                    fontWeight: .w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.outline),
      ),
      child: Padding(
        padding: const .all(14),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              Row(
                crossAxisAlignment: .start,
                children: [
                  SizedBox(
                    width: 92,
                    child: Text(
                      rows[i].$1,
                      style: context.textTheme.labelMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    rows[i].$2,
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: .w700,
                    ),
                  ).expand(),
                ],
              ),
              if (i < rows.length - 1) ...[
                10.h,
                const Divider(height: 1, color: AppColors.outline),
                10.h,
              ],
            ],
          ],
        ),
      ),
    );
  }
}
