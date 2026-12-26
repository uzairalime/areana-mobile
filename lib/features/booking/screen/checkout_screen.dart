import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_icons.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/locator.dart';
import '../../../core/services/session_cubit.dart';
import '../../../core/services/session_state.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_form_listener.dart';
import '../../auth/cubit/auth_repository.dart';
import '../../bookings/cubit/bookings_cubit.dart';
import '../../bookings/model/user_booking.dart';
import '../../conversations/cubit/conversations_cubit.dart';
import '../../profile/cubit/profile_repository.dart';
import '../cubit/booking_cubit.dart';
import '../cubit/booking_state.dart';
import '../model/booking_contact.dart';
import '../widgets/booking_auth_sheet.dart';
import '../widgets/booking_sticky_bar.dart';
import '../widgets/booking_summary_card.dart';
import '../widgets/checkout_sections.dart';
import '../widgets/checkout_your_info.dart';

/// Confirm booking, user-web style: summary, account/guest, promo,
/// pay-at-venue only, price breakdown, confirm. Sections live in
/// `checkout_sections.dart` so this file stays under 500 lines.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _yourInfoKey = GlobalKey<CheckoutYourInfoCardState>();
  var _savingInfo = false;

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
                    SafeArea(
                      bottom: false,
                      child: SizedBox(
                        height: 48,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Text(
                              state.isEditing
                                  ? 'Update booking'
                                  : 'Confirm booking',
                              style: context.textTheme.titleLarge?.copyWith(
                                fontWeight: .w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                onPressed: () {
                                  AppHaptics.selection();
                                  context.pop();
                                },
                                visualDensity: .compact,
                                icon: const Icon(AppIcons.back, size: 16),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ListView(
                      padding: const .fromLTRB(
                        AppSizes.pagePadding,
                        8,
                        AppSizes.pagePadding,
                        24,
                      ),
                      children: [
                        BookingSummaryCard(state: state),
                        AppCard.gap.h,
                        if (isGuest)
                          const CheckoutGuestCallout()
                        else if (session.user != null)
                          CheckoutYourInfoCard(
                            key: _yourInfoKey,
                            user: session.user!,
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
                      enabled: state.canContinue && !_savingInfo,
                      ctaLabel: state.isEditing ? 'Update' : 'Confirm',
                      onPressed: () => _onConfirm(
                        context,
                        isGuest: isGuest,
                        state: state,
                        cubit: cubit,
                        userPhone: session.user?.phone ?? '',
                        userName: session.user?.name ?? '',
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

  Future<void> _onConfirm(
    BuildContext context, {
    required bool isGuest,
    required BookingState state,
    required BookingCubit cubit,
    required String userName,
    required String userPhone,
  }) async {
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
        onLogin: () => context.push('${AppRoutes.login}?next=checkout'),
        onSignup: () => context.push('${AppRoutes.signup}?next=checkout'),
      );
      return;
    }
    if (!isGuest) {
      final info = _yourInfoKey.currentState;
      if (info == null || !info.validate()) return;
      final sessionUser = context.read<SessionCubit>().state.user;
      final incomplete = sessionUser != null && !sessionUser.isProfileCompleted;
      final changed = bookingContactChanged(
        name: info.name,
        phone: info.phone,
        currentName: userName,
        currentPhone: userPhone,
      );
      if (incomplete || changed) {
        setState(() => _savingInfo = true);
        final result = incomplete
            ? await getIt<AuthRepository>().completeProfile(
                name: info.name,
                phone: info.phone,
              )
            : await getIt<ProfileRepository>().updateProfile(
                name: info.name,
                phone: info.phone,
              );
        if (!mounted) return;
        setState(() => _savingInfo = false);
        final error = result.errorOrNull;
        if (error != null) {
          if (incomplete && error.statusCode == 409) {
            final fallback = await getIt<ProfileRepository>().updateProfile(
              name: info.name,
              phone: info.phone,
            );
            if (!mounted) return;
            final fallbackError = fallback.errorOrNull;
            if (fallbackError != null) {
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    fallbackError.message.isEmpty
                        ? 'Could not save your info'
                        : fallbackError.message,
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
              return;
            }
          } else {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  error.message.isEmpty
                      ? 'Could not save your info'
                      : error.message,
                ),
                behavior: SnackBarBehavior.floating,
              ),
            );
            return;
          }
        }
      }
    }
    await cubit.confirmBooking();
  }
}
