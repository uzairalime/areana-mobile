import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/in_app_review_service.dart';
import '../../../core/services/locator.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/map_directions.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/utils/venue_navigation.dart';
import '../../conversations/conversation_navigation.dart';
import '../../../core/widgets/app_button.dart';
import '../widgets/confirmed_share_card.dart';
import '../cubit/booking_cubit.dart';
import '../cubit/booking_state.dart';

class BookingConfirmedScreen extends StatefulWidget {
  const BookingConfirmedScreen({super.key});

  @override
  State<BookingConfirmedScreen> createState() => _BookingConfirmedScreenState();
}

class _BookingConfirmedScreenState extends State<BookingConfirmedScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(getIt<InAppReviewService>().promptAfterBooking());
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        VenueNavigation.leaveConfirmed(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.primary,
        body: BlocBuilder<BookingCubit, BookingState>(
          builder: (context, state) {
            final confirmation = state.confirmation;
            return Stack(
              children: [
                const Positioned(
                  top: -40,
                  right: -60,
                  child: _GlowCircle(size: 220, opacity: 0.18),
                ),
                const Positioned(
                  top: 80,
                  right: 20,
                  child: _GlowCircle(size: 120, opacity: 0.12),
                ),
                // Scrollable, not a fixed Column + Spacer: header +
                // ticket + share card exceed the viewport on shorter
                // phones (was a 65px RenderFlex overflow), and a Spacer
                // cannot shrink below zero to absorb that.
                SingleChildScrollView(
                  child: Column(
                    children: [
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const .fromLTRB(24, 28, 24, 0),
                          child: Column(
                            children: [
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.accent,
                                  shape: .circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.accent.withValues(
                                        alpha: 0.18,
                                      ),
                                      spreadRadius: 10,
                                    ),
                                  ],
                                ),
                                child: const SizedBox(
                                  width: 68,
                                  height: 68,
                                  child: Icon(
                                    Icons.check,
                                    size: 34,
                                    color: AppColors.text,
                                  ),
                                ),
                              ),
                              10.h,
                              Text(
                                'Slot booked!',
                                textAlign: .center,
                                style: context.textTheme.headlineMedium
                                    ?.copyWith(
                                      color: AppColors.onPrimary,
                                      fontSize: 28,
                                      fontWeight: .w800,
                                      letterSpacing: -0.6,
                                    ),
                              ),
                              8.h,
                              Text(
                                confirmation?.payAtGround == true
                                    ? 'Show your booking code at the front desk and pay when you arrive.'
                                    : 'Your payment is confirmed. Show your booking code at the front desk.',
                                textAlign: .center,
                                style: context.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.onPrimary.withValues(
                                    alpha: 0.82,
                                  ),
                                  fontSize: 14,
                                  height: 1.45,
                                ),
                              ).paddingSymmetric(horizontal: 12),
                            ],
                          ),
                        ),
                      ),
                      24.h,
                      if (confirmation != null)
                        _TicketCard(state: state)
                            .paddingSymmetric(horizontal: 20),
                      if (confirmation != null &&
                          confirmation.shareCode.isNotEmpty) ...[
                        16.h,
                        Padding(
                          padding: const .symmetric(horizontal: 20),
                          child: ConfirmedShareCard(
                            shareCode: confirmation.shareCode,
                            venueName: confirmation.venueName,
                            createShare: () =>
                                context.read<BookingCubit>().loadShare(),
                          ),
                        ),
                      ],
                      24.h,
                      SafeArea(
                        top: false,
                        child: Padding(
                          padding: const .fromLTRB(20, 20, 20, 24),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  _IconAction(
                                    label: 'Calendar',
                                    icon: Icons.event_rounded,
                                    onPressed: () =>
                                        _addToCalendar(context, state),
                                  ),
                                  _IconAction(
                                    label: 'Directions',
                                    icon: Icons.near_me_rounded,
                                    onPressed: () =>
                                        _openDirections(context, state),
                                  ),
                                  if (confirmation != null)
                                    _IconAction(
                                      label: 'Chat',
                                      icon: Icons.chat_bubble_outline_rounded,
                                      onPressed: () {
                                        AppHaptics.selection();
                                        ConversationNavigation.openArenaChat(
                                          context,
                                          venueId: confirmation.venueId,
                                          bookingId: confirmation.id,
                                        );
                                      },
                                    ),
                                ],
                              ),
                              16.h,
                              AppButton(
                                label: 'Back to home',
                                showArrow: false,
                                backgroundColor: AppColors.accent,
                                foregroundColor: AppColors.onAccent,
                                onPressed: () {
                                  AppHaptics.medium();
                                  context.go(AppRoutes.home);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ).annotatedRegion(.light),
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const .symmetric(vertical: 6),
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.onPrimary.withValues(alpha: 0.1),
                  shape: .circle,
                  border: Border.all(
                    color: AppColors.onPrimary.withValues(alpha: 0.28),
                  ),
                ),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(icon, color: AppColors.onPrimary, size: 22),
                ),
              ),
              8.h,
              Text(
                label,
                maxLines: 1,
                style: context.textTheme.labelMedium?.copyWith(
                  color: AppColors.onPrimary,
                  fontWeight: .w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _addToCalendar(BuildContext context, BookingState state) async {
  AppHaptics.selection();
  final confirmation = state.confirmation;
  if (confirmation == null) return;
  final day = DateTime.tryParse(
    confirmation.date.length >= 10
        ? confirmation.date.substring(0, 10)
        : confirmation.date,
  );
  if (day == null) return;
  final start = DateTime(
    day.year,
    day.month,
    day.day,
  ).add(Duration(minutes: confirmation.startMinutes));
  final end = DateTime(
    day.year,
    day.month,
    day.day,
  ).add(Duration(minutes: confirmation.endMinutes));
  String stamp(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${value.year}${two(value.month)}${two(value.day)}'
        'T${two(value.hour)}${two(value.minute)}00';
  }

  final uri = Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': confirmation.venueName,
    'dates': '${stamp(start)}/${stamp(end)}',
    'location': confirmation.location,
    'details': '${confirmation.sport} · ${confirmation.courtLabel}',
  });
  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the calendar')),
    );
  }
}

Future<void> _openDirections(BuildContext context, BookingState state) async {
  AppHaptics.selection();
  final venue = state.venue;
  if (venue != null && venue.hasCoordinates) {
    await MapDirections.openVenue(venue);
    return;
  }
  final place = state.confirmation?.location.trim() ?? '';
  if (place.isEmpty) return;
  await MapDirections.openQuery(place);
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({required this.size, required this.opacity});

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: opacity),
        shape: .circle,
      ),
      child: SizedBox(width: size, height: size),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.state});

  final BookingState state;

  @override
  Widget build(BuildContext context) {
    final confirmation = state.confirmation!;
    return Stack(
      clipBehavior: .none,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 40,
                offset: Offset(0, 20),
              ),
            ],
          ),
          child: Column(
            children: [
              Padding(
                padding: const .fromLTRB(20, 20, 20, 18),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: .start,
                      children: [
                        Column(
                          crossAxisAlignment: .start,
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.padelSoft,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusPill,
                                ),
                              ),
                              child: Text(
                                confirmation.sport,
                                style: context.textTheme.labelMedium?.copyWith(
                                  color: AppColors.padel,
                                  fontWeight: .w800,
                                  fontSize: 11,
                                ),
                              ).paddingSymmetric(horizontal: 10, vertical: 5),
                            ),
                            8.h,
                            Text(
                              confirmation.venueName,
                              style: context.textTheme.titleMedium?.copyWith(
                                fontSize: 19,
                                fontWeight: .w800,
                              ),
                            ),
                            4.h,
                            Text(
                              confirmation.location,
                              style: context.textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ).expand(),
                        Column(
                          crossAxisAlignment: .end,
                          children: [
                            Text(
                              'Booking code',
                              style: context.textTheme.labelSmall?.copyWith(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                            4.h,
                            Text(
                              confirmation.code,
                              style: context.textTheme.titleMedium?.copyWith(
                                fontSize: 20,
                                fontWeight: .w800,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    16.h,
                    Row(
                      children: [
                        _TicketMeta(
                          label: 'Date',
                          value: confirmation.dateLabel,
                        ).expand(),
                        _TicketMeta(
                          label: 'Time',
                          value: confirmation.timeLabel,
                        ).expand(),
                      ],
                    ),
                    12.h,
                    Row(
                      children: [
                        _TicketMeta(
                          label: 'Court',
                          value: confirmation.courtLabel,
                        ).expand(),
                        _TicketMeta(
                          label: 'Duration',
                          value: confirmation.durationLabel,
                        ).expand(),
                      ],
                    ),
                  ],
                ),
              ),
              Stack(
                alignment: .center,
                children: [
                  CustomPaint(
                    painter: const _TicketDashPainter(),
                    child: const SizedBox(height: 1, width: double.infinity),
                  ),
                ],
              ),
              Padding(
                padding: const .fromLTRB(20, 16, 20, 20),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: .start,
                      children: [
                        Text(
                          confirmation.payAtGround
                              ? 'Amount due at ground'
                              : 'Amount paid',
                          style: context.textTheme.labelMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        4.h,
                        Text(
                          MoneyFormat.pkr(confirmation.amountDue),
                          style: context.textTheme.headlineSmall?.copyWith(
                            fontSize: 24,
                            fontWeight: .w800,
                          ),
                        ),
                      ],
                    ).expand(),
                    if (confirmation.payAtGround)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.accentSoft,
                          borderRadius: BorderRadius.circular(
                            AppSizes.radiusPill,
                          ),
                        ),
                        child: Text(
                          'Pay at ground',
                          style: context.textTheme.labelMedium?.copyWith(
                            color: AppColors.payBadgeText,
                            fontWeight: .w800,
                            fontSize: 12,
                          ),
                        ).paddingSymmetric(horizontal: 10, vertical: 6),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Positioned(
          left: -12,
          top: 0,
          bottom: 0,
          child: Center(child: _Notch()),
        ),
        const Positioned(
          right: -12,
          top: 0,
          bottom: 0,
          child: Center(child: _Notch()),
        ),
      ],
    );
  }
}

class _Notch extends StatelessWidget {
  const _Notch();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(color: AppColors.primary, shape: .circle),
      child: SizedBox(width: 24, height: 24),
    );
  }
}

class _TicketMeta extends StatelessWidget {
  const _TicketMeta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          label,
          style: context.textTheme.labelSmall?.copyWith(
            color: AppColors.textSecondary,
            fontSize: 11,
          ),
        ),
        4.h,
        Text(
          value,
          style: context.textTheme.titleSmall?.copyWith(
            fontWeight: .w800,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

class _TicketDashPainter extends CustomPainter {
  const _TicketDashPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    const dash = 6.0;
    const gap = 4.0;
    var x = 16.0;
    while (x < size.width - 16) {
      canvas.drawLine(Offset(x, 0), Offset(x + dash, 0), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
