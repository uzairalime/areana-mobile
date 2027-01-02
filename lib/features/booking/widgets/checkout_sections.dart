import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/l10n/app_copy.dart';
import '../screen/promo_scan_screen.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/profile_avatar.dart';
import '../../auth/model/user_model.dart';
import '../cubit/booking_cubit.dart';
import '../cubit/booking_state.dart';

/// Checkout sections, extracted so the checkout screen stays under
/// 500 lines. Pay-at-venue only (user-web launch flow); promo via
/// `GET /bookings/validate-promo`.
class CheckoutGuestCallout extends StatelessWidget {
  const CheckoutGuestCallout({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppCard(child: CheckoutGuestCalloutBody());
  }
}

class CheckoutGuestCalloutBody extends StatelessWidget {
  const CheckoutGuestCalloutBody({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: .start,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const SizedBox(
            width: 40,
            height: 40,
            child: Icon(Icons.person_outline, color: AppColors.primary),
          ),
        ),
        12.w,
        Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              'Booking as a guest',
              style: context.textTheme.titleSmall?.copyWith(
                fontWeight: .w800,
                fontSize: 15,
              ),
            ),
            4.h,
            Text(
              'Log in or create an account to add your name and mobile number. Your court, date and time stay saved.',
              style: context.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ).expand(),
      ],
    );
  }
}

class CheckoutReviewContactCard extends StatelessWidget {
  const CheckoutReviewContactCard({super.key, required this.user, this.onEdit});

  final UserModel user;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final name = user.name.trim().isEmpty ? 'Player' : user.name.trim();
    final phone = user.phone.trim().isNotEmpty
        ? user.phone.trim()
        : 'Add a mobile number';
    return AppCard(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              Text(
                'Your details',
                style: context.textTheme.titleSmall?.copyWith(
                  fontWeight: .w800,
                  fontSize: 16,
                ),
              ).expand(),
              if (onEdit != null)
                Row(
                  mainAxisSize: .min,
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    4.w,
                    Text(
                      'Edit',
                      style: context.textTheme.labelLarge?.copyWith(
                        color: AppColors.primary,
                        fontWeight: .w800,
                      ),
                    ),
                  ],
                ).onTap(onEdit),
            ],
          ),
          14.h,
          Row(
            children: [
              ProfileAvatar(username: name, url: user.avatarUrl, size: 48),
              12.w,
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    name,
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: .w800,
                      fontSize: 16,
                    ),
                  ),
                  4.h,
                  Text(
                    phone,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: user.phone.trim().isEmpty
                          ? AppColors.error
                          : AppColors.textSecondary,
                      fontWeight: .w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ).expand(),
            ],
          ),
        ],
      ),
    );
  }
}

class CheckoutPromoField extends StatelessWidget {
  const CheckoutPromoField({super.key, required this.state});

  final BookingState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookingCubit>();
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          AppCopy.promoCode,
          style: context.textTheme.titleMedium?.copyWith(
            fontSize: 17,
            fontWeight: .w800,
          ),
        ),
        12.h,
        SizedBox(
          height: 52,
          child: Row(
            crossAxisAlignment: .stretch,
            children: [
              TextField(
                controller: cubit.promoController,
                onChanged: cubit.setPromoCode,
                textInputAction: .done,
                onSubmitted: (_) {
                  if (state.promoCode.trim().isEmpty) return;
                  cubit.validatePromo();
                },
                style: context.textTheme.titleSmall,
                decoration: InputDecoration(
                  hintText: AppCopy.enterPromo,
                  isDense: true,
                  contentPadding: .symmetric(horizontal: 14, vertical: 0),
                  prefixIcon: Icon(
                    Icons.local_offer_outlined,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  prefixIconConstraints: BoxConstraints(
                    minWidth: 44,
                    minHeight: 52,
                  ),
                ),
              ).expand(),
              8.w,
              AppButton.outlined(
                label: AppCopy.scanPromo,
                minimumSize: const Size(72, 52),
                onPressed: () async {
                  final code = await Navigator.of(context).push<String>(
                    MaterialPageRoute(
                      builder: (_) => const PromoScanScreen(),
                    ),
                  );
                  if (code == null || code.trim().isEmpty) return;
                  cubit.promoController.text = code.trim();
                  cubit.setPromoCode(code.trim());
                  await cubit.validatePromo();
                },
              ),
              8.w,
              AppButton(
                label: AppCopy.apply,
                showArrow: false,
                loading: state.promoStatus.isLoading,
                minimumSize: const Size(96, 52),
                onPressed: state.promoCode.trim().isEmpty
                    ? null
                    : cubit.validatePromo,
              ),
            ],
          ),
        ),
        if (state.promo != null) ...[
          8.h,
          Text(
            'Promo ${state.promo!.code} applied — '
            '${MoneyFormat.pkr(state.promo!.discount)} off.',
            style: context.textTheme.bodySmall?.copyWith(
              color: AppColors.primary,
              fontWeight: .w700,
            ),
          ),
        ],
        if (state.promoError.isNotEmpty) ...[
          8.h,
          Text(
            state.promoError,
            style: context.textTheme.bodySmall?.copyWith(
              color: AppColors.error,
            ),
          ),
        ],
      ],
    );
  }
}

class CheckoutPayGroundCard extends StatelessWidget {
  const CheckoutPayGroundCard({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      selected: true,
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_outlined, color: AppColors.primary),
              12.w,
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    'Pay at ground',
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: .w800,
                    ),
                  ),
                  2.h,
                  Text(
                    'Pay by cash or card at the front desk when you arrive.',
                    style: context.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ).expand(),
              const Icon(Icons.check_circle, color: AppColors.primary),
            ],
          ),
          12.h,
          Text(
            'Please arrive 10 minutes before your slot so the desk can check you in.',
            style: context.textTheme.bodySmall?.copyWith(
              color: AppColors.textBody,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class CheckoutPriceCard extends StatelessWidget {
  const CheckoutPriceCard({super.key, required this.state});

  final BookingState state;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _PriceRow(
            label: 'Court fee',
            value: MoneyFormat.pkr(
              state.offerSaving > 0 ? state.originalTotal : state.grossTotal,
            ),
          ),
          if (state.offerSaving > 0) ...[
            8.h,
            _PriceRow(
              label: state.offerTitle ?? 'Offer',
              value: '- ${MoneyFormat.pkr(state.offerSaving)}',
            ),
          ],
          if (state.discount > 0) ...[
            8.h,
            _PriceRow(
              label: 'Promo discount',
              value: '- ${MoneyFormat.pkr(state.discount)}',
            ),
          ],
          8.h,
          const Divider(height: 1),
          12.h,
          Row(
            children: [
              Text(
                'Due at ground',
                style: context.textTheme.titleSmall?.copyWith(
                  fontWeight: .w800,
                  fontSize: 15,
                ),
              ).expand(),
              Text(
                MoneyFormat.pkr(state.total),
                style: context.textTheme.titleMedium?.copyWith(
                  fontWeight: .w800,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          8.h,
          Text(
            'Nothing is charged online. The arena confirms your slot.',
            style: context.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: context.textTheme.bodyMedium).expand(),
        Text(
          value,
          style: context.textTheme.titleSmall?.copyWith(fontWeight: .w600),
        ),
      ],
    );
  }
}
