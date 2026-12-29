import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/locator.dart';
import '../../../core/services/session_cubit.dart';
import '../../../core/services/session_state.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_form_listener.dart';
import '../../bookings/cubit/bookings_cubit.dart';
import '../../bookings/model/user_booking.dart';
import '../../conversations/cubit/conversations_cubit.dart';
import '../cubit/booking_cubit.dart';
import '../cubit/booking_state.dart';
import '../model/booking_contact.dart';
import '../widgets/booking_auth_sheet.dart';
import '../widgets/booking_step_header.dart';
import '../widgets/booking_sticky_bar.dart';
import '../widgets/booking_summary_card.dart';
import '../widgets/checkout_sections.dart';

/// Step 3: review the slot, contact, promo and price, then confirm.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  var _sentToDetails = false;

  static void _syncListsAfterConfirm(BookingState state) {
    final confirmation = state.confirmation;
    if (confirmation != null && getIt.isRegistered<BookingsCubit>()) {
      final bookings = getIt<BookingsCubit>();
      bookings.ingestUpcoming(
        UserBooking.fromConfirmation(confirmation, venue: state.venue),
      );
      unawaited(bookings.refresh());
    }
    if (getIt.isRegistered<ConversationsCubit>()) {
      unawaited(getIt<ConversationsCubit>().refresh());
    }
  }

  Future<void> _onConfirm(
    BuildContext context, {
    required bool isGuest,
    required BookingState state,
    required String userName,
    required String userPhone,
  }) async {
    AppHaptics.medium();
    if (isGuest && !state.isEditing) {
      await showBookingAuthSheet(
        context,
        title: 'Log in to confirm your booking',
        body: 'Create a free account or log in to lock this slot. Nothing is paid until you arrive.',
        dismissLabel: 'Back to booking',
        summaryTitle:
            '${state.selectedCourt?.name ?? 'Court'} · ${state.venue?.sport ?? ''}',
        summaryMeta: state.summaryLine,
        summaryAmount: state.total,
        onLogin: () => context.push('${AppRoutes.login}?next=details'),
        onSignup: () => context.push('${AppRoutes.signup}?next=details'),
      );
      return;
    }
    if (!state.isEditing && bookingContactIssue(userName, userPhone) != null) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.push('${AppRoutes.bookingDetails}?from=review');
      }
      return;
    }
    await context.read<BookingCubit>().confirmBooking();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<SessionCubit, SessionState>(
        builder: (context, session) {
          return BlocBuilder<BookingCubit, BookingState>(
            builder: (context, state) {
              final cubit = context.read<BookingCubit>();
              final isGuest = !session.isAuthenticated;
              final user = session.user;
              if (!_sentToDetails &&
                  !state.isEditing &&
                  !isGuest &&
                  user != null &&
                  bookingContactIssue(user.name, user.phone) != null) {
                _sentToDetails = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  context.pushReplacement(AppRoutes.bookingDetails);
                });
              }
              return AppFormListener(
                status: state.confirmStatus,
                errorMessage: state.errorMessage,
                loadingTitle: state.isEditing
                    ? 'Updating booking'
                    : 'Confirming',
                errorTitle: state.isEditing
                    ? 'Could not update booking'
                    : 'Booking failed',
                onSuccess: () {
                  final current = cubit.state;
                  if (current.slotUpdated) {
                    if (getIt.isRegistered<BookingsCubit>()) {
                      unawaited(getIt<BookingsCubit>().refresh());
                    }
                    final messenger = ScaffoldMessenger.of(context);
                    if (context.canPop()) context.pop();
                    if (context.canPop()) context.pop();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text(
                          'New time requested for this booking. It stays on the current slot until the arena confirms.',
                        ),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    return;
                  }
                  _syncListsAfterConfirm(current);
                  context.push(AppRoutes.bookingConfirmed);
                },
                onErrorDismissed: cubit.clearConfirmError,
                child: Column(
                  children: [
                    BookingStepHeader(
                      title: state.isEditing
                          ? 'Update booking'
                          : 'Review and confirm',
                      step: state.isEditing ? 2 : 3,
                      total: state.isEditing ? 2 : 3,
                      stepLabel: state.isEditing
                          ? 'Confirm the new time'
                          : null,
                      onBack: () => context.pop(),
                    ),
                    ListView(
                      padding: const .fromLTRB(
                        AppSizes.pagePadding,
                        4,
                        AppSizes.pagePadding,
                        24,
                      ),
                      children: [
                        BookingSummaryCard(state: state),
                        AppCard.gap.h,
                        if (isGuest)
                          const CheckoutGuestCallout()
                        else if (user != null)
                          CheckoutReviewContactCard(
                            user: user,
                            onEdit: state.isEditing
                                ? null
                                : () {
                                    AppHaptics.selection();
                                    if (context.canPop()) {
                                      context.pop();
                                    } else {
                                      context.push(
                                        '${AppRoutes.bookingDetails}?from=review',
                                      );
                                    }
                                  },
                          ),
                        AppSizes.spaceLg.h,
                        CheckoutPromoField(state: state),
                        AppSizes.spaceLg.h,
                        Text(
                          'How would you like to pay?',
                          style: context.textTheme.titleMedium?.copyWith(
                            fontSize: 17,
                            fontWeight: .w800,
                          ),
                        ),
                        12.h,
                        const CheckoutPayGroundCard(),
                        AppCard.gap.h,
                        AppCard(
                          borderColor: AppColors.textDisabled,
                          child: Text(
                            'Please arrive 10 minutes before your slot so the desk can check you in.',
                            style: context.textTheme.bodySmall?.copyWith(
                              color: AppColors.textBody,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ),
                        AppSizes.spaceLg.h,
                        CheckoutPriceCard(state: state),
                      ],
                    ).expand(),
                    BookingStickyBar(
                      enabled: state.canContinue,
                      ctaLabel: state.isEditing ? 'Update' : 'Confirm booking',
                      onPressed: () => _onConfirm(
                        context,
                        isGuest: isGuest,
                        state: state,
                        userPhone: user?.phone ?? '',
                        userName: user?.name ?? '',
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    ).annotatedRegion(.dark);
  }
}
