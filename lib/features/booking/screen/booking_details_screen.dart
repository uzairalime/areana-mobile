import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/session_cubit.dart';
import '../../../core/services/session_state.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_form_listener.dart';
import '../cubit/booking_cubit.dart';
import '../cubit/booking_state.dart';
import '../widgets/booking_auth_sheet.dart';
import '../widgets/booking_details_form.dart';
import '../widgets/booking_details_recap.dart';
import '../widgets/booking_step_header.dart';
import '../widgets/booking_sticky_bar.dart';
import '../widgets/checkout_sections.dart';

/// Step 2: confirm or update the name and mobile used for this booking.
class BookingDetailsScreen extends StatelessWidget {
  const BookingDetailsScreen({super.key});

  Future<void> _onContinue(
    BuildContext context, {
    required bool isGuest,
    required BookingState state,
  }) async {
    AppHaptics.medium();
    if (isGuest) {
      await showBookingAuthSheet(
        context,
        title: 'Log in to add your details',
        body: 'Create a free account or log in so the arena can reach you. Your court, date and time stay saved.',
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
    await context.read<BookingCubit>().saveContact();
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
              if (state.venue == null || !state.canContinue) {
                return Column(
                  children: [
                    BookingStepHeader(
                      title: 'Your details',
                      step: 2,
                      onBack: () => context.pop(),
                    ),
                    Text(
                      'Choose a court, date and time first.',
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ).center().expand(),
                  ],
                );
              }
              return AppFormListener(
                status: state.contactStatus,
                errorMessage: state.errorMessage,
                loadingTitle: 'Saving details',
                errorTitle: 'Could not save details',
                onSuccess: () {
                  cubit.clearContactStatus();
                  final fromReview =
                      GoRouterState.of(context).uri.queryParameters['from'] ==
                      'review';
                  if (fromReview && context.canPop()) {
                    context.pop();
                    return;
                  }
                  context.push(AppRoutes.checkout);
                },
                onErrorDismissed: cubit.clearContactStatus,
                child: Column(
                  children: [
                    BookingStepHeader(
                      title: 'Your details',
                      step: 2,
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
                        BookingDetailsRecap(state: state),
                        AppSizes.spaceLg.h,
                        if (isGuest)
                          const CheckoutGuestCallout()
                        else if (user != null)
                          BookingDetailsForm(user: user),
                      ],
                    ).expand(),
                    BookingStickyBar(
                      enabled: state.canContinue,
                      meta: state.canContinue
                          ? '${state.selectedCourt?.name} · ${state.summaryLine}'
                          : null,
                      total: state.canContinue ? state.total : null,
                      ctaLabel: isGuest ? 'Log in to continue' : 'Continue',
                      onPressed: () =>
                          _onContinue(context, isGuest: isGuest, state: state),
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
