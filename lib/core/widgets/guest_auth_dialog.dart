import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/cubit/auth_cubit.dart';
import '../../features/auth/cubit/auth_state.dart';
import '../../features/auth/model/user_model.dart';
import '../../features/auth/widgets/auth_done_step.dart';
import '../../features/auth/widgets/auth_signup_step.dart';
import '../../features/auth/widgets/auth_widgets.dart';
import '../../features/auth/widgets/otp_verify_panel.dart';
import '../../features/profile/legal_page.dart';
import '../../features/profile/model/legal_doc.dart';
import '../consts/app_colors.dart';
import '../consts/app_sizes.dart';
import '../consts/app_strings.dart';
import '../extensions/extensions.dart';
import '../router/app_router.dart';
import '../services/locator.dart';
import '../services/session_cubit.dart';
import '../utils/app_haptics.dart';
import '../utils/validators.dart';
import 'app_button.dart';
import 'app_dialog.dart';
import 'app_form_listener.dart';
import 'app_text_field.dart';
import 'capture_mask.dart';
import 'pitchside_mark.dart';

/// Why a guest hit a signed-in surface. Copy stays short, like the auth sheet.
enum GuestAuthReason { notifications, chat, generic }

extension GuestAuthReasonX on GuestAuthReason {
  String get title => switch (this) {
    .notifications => 'Sign in to see alerts',
    .chat => 'Sign in to chat',
    .generic => 'Sign in to continue',
  };

  String get message => switch (this) {
    .notifications =>
      'Booking confirmations, reminders, and slot updates live here.',
    .chat => 'Talk with the arena after you book a court.',
    .generic => 'Create an account or log in to keep going.',
  };
}

/// Returns `true` when the player is already signed in, or finishes auth.
Future<bool> ensureSignedIn(
  BuildContext context, {
  GuestAuthReason reason = GuestAuthReason.generic,
}) async {
  if (_isSignedIn(context)) return true;
  return showGuestAuthDialog(context, reason: reason);
}

/// ReelStay-style guest gate. Same scale/fade as the delete-account dialog.
Future<bool> showGuestAuthDialog(
  BuildContext context, {
  GuestAuthReason reason = GuestAuthReason.generic,
}) async {
  if (_isSignedIn(context)) return true;
  AppHaptics.light();
  final cubit = getIt.isRegistered<AuthCubit>() ? getIt<AuthCubit>() : null;
  final result = await showAppDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'GuestAuthDialog',
    builder: (dialogContext) {
      final dialog = GuestAuthDialog(reason: reason);
      if (cubit == null) return dialog;
      return BlocProvider.value(value: cubit, child: dialog);
    },
  );
  await cubit?.close();
  if (result == true) return true;
  if (!context.mounted) return false;
  return _isSignedIn(context);
}

bool _isSignedIn(BuildContext context) {
  try {
    return context.read<SessionCubit>().state.isAuthenticated;
  } on FlutterError {
    return false;
  }
}

AuthCubit? _authCubitOf(BuildContext context) {
  try {
    return BlocProvider.of<AuthCubit>(context, listen: false);
  } on FlutterError {
    return null;
  }
}

/// Full-screen guest placeholder that opens [showGuestAuthDialog] once.
class GuestAuthPrompt extends StatefulWidget {
  const GuestAuthPrompt({
    super.key,
    required this.reason,
    this.showBack = false,
  });

  final GuestAuthReason reason;
  final bool showBack;

  @override
  State<GuestAuthPrompt> createState() => _GuestAuthPromptState();
}

class _GuestAuthPromptState extends State<GuestAuthPrompt> {
  var _opened = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _open() async {
    if (_opened || !mounted) return;
    _opened = true;
    await showGuestAuthDialog(context, reason: widget.reason);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const .symmetric(horizontal: AppSizes.pagePadding),
          child: Column(
            children: [
              if (widget.showBack)
                Align(
                  alignment: .centerLeft,
                  child: IconButton(
                    onPressed: () {
                      AppHaptics.selection();
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.home);
                      }
                    },
                    icon: const Icon(Icons.arrow_back_rounded, size: 20),
                    color: AppColors.text,
                  ),
                ),
              const Spacer(),
              Text(
                widget.reason.title,
                textAlign: .center,
                style: context.textTheme.headlineSmall?.copyWith(
                  fontWeight: .w800,
                  letterSpacing: -0.4,
                ),
              ),
              10.h,
              Text(
                widget.reason.message,
                textAlign: .center,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              22.h,
              AppButton(
                label: 'Sign in',
                showArrow: false,
                onPressed: () {
                  _opened = false;
                  _open();
                },
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

class GuestAuthDialog extends StatefulWidget {
  const GuestAuthDialog({super.key, required this.reason});

  final GuestAuthReason reason;

  @override
  State<GuestAuthDialog> createState() => _GuestAuthDialogState();
}

class _GuestAuthDialogState extends State<GuestAuthDialog> {
  var _emailOpen = false;

  void _close([bool signedIn = false]) {
    Navigator.of(context).pop(signedIn);
  }

  void _openAuthRoute() {
    final router = GoRouter.maybeOf(context);
    _close(false);
    if (router == null) return;
    router.push(AppRoutes.auth);
  }

  void _openLegal(LegalDocType type) {
    openLegalPage(context, type);
  }

  Future<void> _onSignedIn() async {
    if (!mounted) return;
    final cubit = _authCubitOf(context);
    UserModel? user;
    try {
      user = context.read<SessionCubit>().state.user;
    } on FlutterError {
      user = null;
    }
    if (user != null && !user.isProfileCompleted) {
      _close(false);
      GoRouter.maybeOf(context)?.go(AppRoutes.auth);
      return;
    }
    if (cubit?.state.step == AuthStep.signup ||
        cubit?.state.step == AuthStep.done) {
      return;
    }
    _close(true);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _authCubitOf(context);
    final media = MediaQuery.of(context);
    final maxHeight = media.size.height * 0.88;
    final bottomInset = media.viewInsets.bottom;

    Widget card = _DialogCard(
      reason: widget.reason,
      emailOpen: _emailOpen,
      onClose: () => _close(false),
      onEmail: () => setState(() => _emailOpen = true),
      onBack: () {
        if (cubit != null && cubit.state.step != AuthStep.email) {
          cubit.backStep();
          return;
        }
        setState(() => _emailOpen = false);
      },
      onLegal: _openLegal,
      onAuthFallback: _openAuthRoute,
    );

    if (cubit != null) {
      card = BlocBuilder<AuthCubit, AuthState>(
        buildWhen: (previous, current) =>
            previous.status != current.status ||
            previous.step != current.step ||
            previous.errorMessage != current.errorMessage ||
            previous.noticeMessage != current.noticeMessage ||
            previous.loaderTitle != current.loaderTitle ||
            previous.errorTitle != current.errorTitle,
        builder: (context, state) {
          return AppFormListener(
            status: state.status,
            errorMessage: state.errorMessage,
            loadingTitle: state.loaderTitle.isEmpty
                ? 'Please wait'
                : state.loaderTitle,
            errorTitle: state.errorTitle.isEmpty
                ? 'Something went wrong'
                : state.errorTitle,
            onSuccess: _onSignedIn,
            onErrorDismissed: cubit.clearError,
            child: _DialogCard(
              reason: widget.reason,
              emailOpen: _emailOpen || state.step != AuthStep.email,
              onClose: () => _close(false),
              onEmail: () => setState(() => _emailOpen = true),
              onBack: () {
                if (state.step != AuthStep.email) {
                  cubit.backStep();
                  return;
                }
                setState(() => _emailOpen = false);
              },
              onLegal: _openLegal,
              onAuthFallback: _openAuthRoute,
              notice: state.noticeMessage,
              step: state.step,
            ),
          );
        },
      );
    }

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + bottomInset),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 400, maxHeight: maxHeight),
            child: card,
          ),
        ),
      ),
    );
  }
}

class _DialogCard extends StatelessWidget {
  const _DialogCard({
    required this.reason,
    required this.emailOpen,
    required this.onClose,
    required this.onEmail,
    required this.onBack,
    required this.onLegal,
    required this.onAuthFallback,
    this.notice = '',
    this.step = AuthStep.email,
  });

  final GuestAuthReason reason;
  final bool emailOpen;
  final VoidCallback onClose;
  final VoidCallback onEmail;
  final VoidCallback onBack;
  final ValueChanged<LegalDocType> onLegal;
  final VoidCallback onAuthFallback;
  final String notice;
  final AuthStep step;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const .fromLTRB(20, 16, 20, 18),
        child: Column(
          mainAxisSize: .min,
          children: [
            _Header(
              showBack: emailOpen || step != AuthStep.email,
              onBack: onBack,
              onClose: onClose,
            ),
            if (notice.isNotEmpty) ...[
              10.h,
              DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                ),
                child: Padding(
                  padding: const .symmetric(horizontal: 12, vertical: 10),
                  child: Text(
                    notice,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: .w600,
                    ),
                  ),
                ),
              ),
            ],
            8.h,
            Flexible(
              child: SingleChildScrollView(
                child: switch (step) {
                  AuthStep.email when !emailOpen => _WelcomeBody(
                    reason: reason,
                    onEmail: onEmail,
                    onLegal: onLegal,
                    onAuthFallback: onAuthFallback,
                  ),
                  AuthStep.email => _EmailBody(
                    onLegal: onLegal,
                    onAuthFallback: onAuthFallback,
                  ),
                  AuthStep.code => _OtpBody(),
                  AuthStep.signup => const SizedBox(
                    height: 460,
                    child: AuthSignupStep(),
                  ),
                  AuthStep.done => SizedBox(
                    height: 320,
                    child: AuthDoneStep(
                      onContinue: () => Navigator.of(context).pop(true),
                    ),
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.showBack,
    required this.onBack,
    required this.onClose,
  });

  final bool showBack;
  final VoidCallback onBack;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showBack)
          _RoundIconButton(icon: Icons.arrow_back_rounded, onTap: onBack)
        else ...[
          const PitchsideMark(size: 28, radius: 8),
          8.w,
          Text(
            AppStrings.appName,
            style: context.textTheme.titleMedium?.copyWith(
              fontWeight: .w800,
              letterSpacing: -0.3,
            ),
          ),
        ],
        const Spacer(),
        _RoundIconButton(icon: Icons.close_rounded, onTap: onClose),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: AppColors.outline)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(icon, size: 18, color: AppColors.text),
        ),
      ),
    );
  }
}

class _WelcomeBody extends StatelessWidget {
  const _WelcomeBody({
    required this.reason,
    required this.onEmail,
    required this.onLegal,
    required this.onAuthFallback,
  });

  final GuestAuthReason reason;
  final VoidCallback onEmail;
  final ValueChanged<LegalDocType> onLegal;
  final VoidCallback onAuthFallback;

  @override
  Widget build(BuildContext context) {
    final cubit = _authCubitOf(context);
    final showGoogle = cubit?.showGoogleSignIn ?? true;
    final showApple = cubit?.showAppleSignIn ?? false;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        10.h,
        Text(
          reason.title,
          style: context.textTheme.headlineSmall?.copyWith(
            fontSize: 26,
            fontWeight: .w800,
            letterSpacing: -0.5,
            height: 1.15,
          ),
        ),
        8.h,
        Text(
          reason.message,
          style: context.textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        22.h,
        if (showApple) ...[
          SocialAuthButton.apple(
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              if (cubit == null) {
                onAuthFallback();
                return;
              }
              cubit.continueWithApple();
            },
          ),
          10.h,
        ],
        if (showGoogle) ...[
          SocialAuthButton.google(
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              if (cubit == null) {
                onAuthFallback();
                return;
              }
              cubit.continueWithGoogle();
            },
          ),
          10.h,
        ],
        _EmailContinueButton(onPressed: onEmail),
        18.h,
        _LoginRow(onLogin: onEmail),
        14.h,
        _LegalLine(onLegal: onLegal),
      ],
    );
  }
}

class _EmailBody extends StatelessWidget {
  const _EmailBody({required this.onLegal, required this.onAuthFallback});

  final ValueChanged<LegalDocType> onLegal;
  final VoidCallback onAuthFallback;

  @override
  Widget build(BuildContext context) {
    final cubit = _authCubitOf(context);
    if (cubit == null) {
      return Column(
        crossAxisAlignment: .stretch,
        children: [
          10.h,
          Text(
            'Create your account',
            style: context.textTheme.headlineSmall?.copyWith(
              fontSize: 26,
              fontWeight: .w800,
              letterSpacing: -0.5,
            ),
          ),
          8.h,
          Text(
            'Enter your email and we will send a login code.',
            style: context.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          18.h,
          AppButton(
            label: 'Continue',
            showArrow: false,
            onPressed: onAuthFallback,
          ),
        ],
      );
    }

    final showGoogle = cubit.showGoogleSignIn;
    final showApple = cubit.showAppleSignIn;
    return Form(
      key: cubit.emailFormKey,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          10.h,
          Text(
            'Create your account',
            style: context.textTheme.headlineSmall?.copyWith(
              fontSize: 26,
              fontWeight: .w800,
              letterSpacing: -0.5,
            ),
          ),
          8.h,
          Text(
            'Enter your email and we will send a login code.',
            style: context.textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          18.h,
          CaptureMask(
            child: AppTextField(
              label: 'Email',
              controller: cubit.emailController,
              icon: Icons.mail_outline,
              hint: 'you@example.com',
              keyboardType: .emailAddress,
              onChanged: (_) => cubit.clearError(),
              validator: AppValidators.email,
            ),
          ),
          16.h,
          AppButton(
            label: 'Continue',
            showArrow: false,
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              cubit.requestOtp();
            },
          ),
          if (showGoogle || showApple) ...[16.h, const AuthOrDivider(), 16.h],
          if (showApple) ...[
            SocialAuthButton.apple(
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                cubit.continueWithApple();
              },
            ),
            10.h,
          ],
          if (showGoogle)
            SocialAuthButton.google(
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                cubit.continueWithGoogle();
              },
            ),
          16.h,
          _LoginRow(
            onLogin: () {
              FocusManager.instance.primaryFocus?.unfocus();
              cubit.requestOtp();
            },
          ),
          12.h,
          _LegalLine(onLegal: onLegal),
        ],
      ),
    );
  }
}

class _OtpBody extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final cubit = _authCubitOf(context);
    if (cubit == null) return const SizedBox.shrink();
    return SizedBox(
      height: 340,
      child: OtpVerifyPanel(
        email: cubit.emailController.text.trim(),
        onVerify: cubit.verifyCode,
        onResend: cubit.resendOtp,
      ),
    );
  }
}

class _EmailContinueButton extends StatelessWidget {
  const _EmailContinueButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSizes.buttonHeight,
      width: double.infinity,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.text,
          side: const BorderSide(color: AppColors.border),
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisAlignment: .center,
          children: [
            const Icon(Icons.mail_outline_rounded, size: 20),
            10.w,
            Text(
              'Continue with email',
              style: context.textTheme.labelLarge?.copyWith(fontWeight: .w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginRow extends StatelessWidget {
  const _LoginRow({required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: 'Already on ${AppStrings.appName}? ',
        style: context.textTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
        ),
        children: [
          WidgetSpan(
            alignment: .middle,
            child: GestureDetector(
              onTap: onLogin,
              child: Text(
                'Log in',
                style: context.textTheme.bodyMedium?.copyWith(
                  color: AppColors.text,
                  fontWeight: .w800,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
      textAlign: .center,
    );
  }
}

class _LegalLine extends StatelessWidget {
  const _LegalLine({required this.onLegal});

  final ValueChanged<LegalDocType> onLegal;

  @override
  Widget build(BuildContext context) {
    final base = context.textTheme.bodySmall?.copyWith(
      color: AppColors.textSecondary,
      height: 1.4,
    );
    final link = base?.copyWith(
      color: AppColors.text,
      fontWeight: .w700,
      decoration: TextDecoration.underline,
    );
    return Text.rich(
      TextSpan(
        text: 'By continuing you agree to the ',
        style: base,
        children: [
          WidgetSpan(
            alignment: .middle,
            child: GestureDetector(
              onTap: () => onLegal(LegalDocType.terms),
              child: Text('Terms', style: link),
            ),
          ),
          TextSpan(text: ' and ', style: base),
          WidgetSpan(
            alignment: .middle,
            child: GestureDetector(
              onTap: () => onLegal(LegalDocType.privacy),
              child: Text('Privacy Policy', style: link),
            ),
          ),
          TextSpan(text: '.', style: base),
        ],
      ),
      textAlign: .center,
    );
  }
}
