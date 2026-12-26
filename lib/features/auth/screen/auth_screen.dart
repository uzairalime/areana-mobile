import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/session_cubit.dart';
import '../../../core/services/session_state.dart';
import '../../../core/utils/auth_navigation.dart';
import '../../booking/model/booking_profile_gate.dart';
import '../../../core/widgets/app_form_listener.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';
import '../widgets/auth_already_signed_in.dart';
import '../widgets/auth_done_step.dart';
import '../widgets/auth_email_step.dart';
import '../widgets/auth_signup_step.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/otp_verify_panel.dart';

/// Player auth: email OTP, Google (Android + iOS), Apple (iOS only).
/// New accounts complete name + phone after the first verified session.
class AuthScreen extends StatelessWidget {
  const AuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final next = AuthNavigation.nextOf(context);
    final onProfileStep = context.select<AuthCubit, bool>(
      (cubit) => cubit.state.step == AuthStep.signup,
    );
    return PopScope(
      canPop: !onProfileStep,
      child: Scaffold(
      body: BlocBuilder<AuthCubit, AuthState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.step != current.step ||
            previous.errorMessage != current.errorMessage ||
            previous.noticeMessage != current.noticeMessage ||
            previous.loaderTitle != current.loaderTitle ||
            previous.errorTitle != current.errorTitle ||
            previous.welcomePromoCode != current.welcomePromoCode ||
            previous.referralNotice != current.referralNotice,
        builder: (context, state) {
          final cubit = context.read<AuthCubit>();
          return AppFormListener(
            status: state.status,
            errorMessage: state.errorMessage,
            loadingTitle: state.loaderTitle.isEmpty
                ? 'Please wait'
                : state.loaderTitle,
            errorTitle: state.errorTitle.isEmpty
                ? 'Something went wrong'
                : state.errorTitle,
            onSuccess: () =>
                AuthNavigation.afterAuthSuccess(context, next: next),
            onErrorDismissed: cubit.clearError,
            child: Column(
              children: [
                AuthTopBar(
                  onBack: () {
                    if (state.step == AuthStep.email) {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.home);
                      }
                      return;
                    }
                    cubit.backStep();
                  },
                ),
                if (state.noticeMessage.isNotEmpty)
                  Container(
                    margin: const .fromLTRB(24, 0, 24, 12),
                    padding: const .symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                    ),
                    child: Text(
                      state.noticeMessage,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: .w600,
                      ),
                    ),
                  ),
                BlocBuilder<SessionCubit, SessionState>(
                  builder: (context, sessionState) {
                    final canSkipProfile =
                        sessionState.isAuthenticated &&
                        isBookingNext(next) &&
                        !sessionState.user!.isProfileCompleted;
                    if (sessionState.isAuthenticated &&
                        (sessionState.user!.isProfileCompleted ||
                            canSkipProfile) &&
                        (state.step != AuthStep.signup || canSkipProfile) &&
                        state.step != AuthStep.done &&
                        !state.status.isSuccess) {
                      return AuthAlreadySignedIn(
                        email: sessionState.user?.email ?? '',
                        onContinue: () => AuthNavigation.afterAuthSuccess(
                          context,
                          next: next,
                        ),
                      );
                    }
                    return switch (state.step) {
                      AuthStep.email => AuthEmailStep(
                        onGuestContinue: () => context.go(AppRoutes.home),
                      ),
                      AuthStep.code => OtpVerifyPanel(
                        email: cubit.emailController.text.trim(),
                        onVerify: cubit.verifyCode,
                        onResend: cubit.resendOtp,
                      ),
                      AuthStep.signup => const AuthSignupStep(),
                      AuthStep.done => AuthDoneStep(
                        onContinue: () => AuthNavigation.afterAuthSuccess(
                          context,
                          next: next,
                        ),
                      ),
                    };
                  },
                ).expand(),
              ],
            ),
          );
        },
      ).safeArea(),
      ).annotatedRegion(.dark),
    );
  }
}
