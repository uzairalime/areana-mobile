import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/models/country_dial_code.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_phone_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../cubit/auth_cubit.dart';

/// Profile details are saved with the verified session; no OTP is replayed.
class AuthSignupStep extends StatefulWidget {
  const AuthSignupStep({super.key});

  @override
  State<AuthSignupStep> createState() => _AuthSignupStepState();
}

class _AuthSignupStepState extends State<AuthSignupStep> {
  CountryDialCode _country = CountryDialCode.pakistan;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<AuthCubit>();
    final phone = cubit.phoneController.text;
    if (phone.trim().isEmpty) return;
    _country = CountryDialCode.fromPhone(phone);
    final national = CountryDialCode.nationalNumber(phone, _country);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      cubit.phoneController.text = national;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AuthCubit>();
    return Form(
      key: cubit.signupFormKey,
      child: ListView(
        padding: const .fromLTRB(24, 12, 24, 24),
        children: [
          Text('Complete your profile', style: context.textTheme.headlineLarge),
          8.h,
          Text(
            "Just a few details and you're in.",
            style: context.textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: .w500,
              height: 1.45,
            ),
          ),
          AppSizes.spaceMd.h,
          AppTextField(
            label: 'Full name',
            controller: cubit.nameController,
            icon: Icons.person_outline,
            hint: 'Your name',
            onChanged: (_) => cubit.clearError(),
            validator: (value) => AppValidators.requiredField(
              value,
              message: 'Please tell us your name.',
            ),
          ),
          AppSizes.spaceMd.h,
          AppPhoneField(
            controller: cubit.phoneController,
            country: _country,
            onCountryChanged: (next) => setState(() => _country = next),
            validator: AppValidators.nationalPhone,
          ),
          AppSizes.spaceMd.h,
          AppTextField(
            label: 'City (optional)',
            controller: cubit.cityController,
            icon: Icons.location_city_outlined,
            hint: 'Lahore',
            onChanged: (_) => cubit.clearError(),
          ),
          AppSizes.spaceMd.h,
          AppTextField(
            label: 'Referral code (optional)',
            controller: cubit.referralController,
            icon: Icons.card_giftcard_outlined,
            hint: 'Friend\'s referral code',
            onChanged: (_) => cubit.clearError(),
          ),
          AppSizes.spaceMd.h,
          AppSizes.spaceLg.h,
          AppButton(
            label: 'Complete profile',
            showArrow: false,
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              cubit.verifySignup(
                phone: _country.compose(cubit.phoneController.text),
              );
            },
          ),
          AppSizes.spaceMd.h,
          TextButton(
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              cubit.switchAccount();
            },
            child: const Text('Sign in with a different account'),
          ).center(),
        ],
      ),
    );
  }
}
