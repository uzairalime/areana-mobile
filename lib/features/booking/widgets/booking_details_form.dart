import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/models/country_dial_code.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_phone_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../auth/model/user_model.dart';
import '../cubit/booking_cubit.dart';
import '../cubit/booking_state.dart';
import '../model/booking_contact.dart';
import 'booking_details_recap.dart';
import 'checkout_sections.dart';

/// One sheet for step 2: recap, then name and mobile, filling the
/// remaining height so the card does not leave an empty band.
class BookingDetailsSheet extends StatelessWidget {
  const BookingDetailsSheet({
    super.key,
    required this.state,
    required this.isGuest,
    this.user,
  });

  final BookingState state;
  final bool isGuest;
  final UserModel? user;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: AppCard(
        child: Column(
          crossAxisAlignment: .start,
          children: [
            BookingDetailsRecap(state: state),
            14.h,
            const Divider(height: 1, color: AppColors.outline),
            14.h,
            if (isGuest)
              const CheckoutGuestCalloutBody()
            else if (user != null)
              BookingDetailsForm(user: user!).expand(),
          ],
        ),
      ),
    );
  }
}

/// Name and mobile for the booking. Country is local UI state; the
/// cubit owns the form key and controllers.
class BookingDetailsForm extends StatefulWidget {
  const BookingDetailsForm({super.key, required this.user});

  final UserModel user;

  @override
  State<BookingDetailsForm> createState() => _BookingDetailsFormState();
}

class _BookingDetailsFormState extends State<BookingDetailsForm> {
  late CountryDialCode _country;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<BookingCubit>();
    cubit.syncContactFromUser(widget.user);
    _country = cubit.contactCountry;
  }

  @override
  void didUpdateWidget(BookingDetailsForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      final cubit = context.read<BookingCubit>();
      cubit.syncContactFromUser(widget.user);
      _country = cubit.contactCountry;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BookingCubit>();
    final google = (widget.user.provider ?? '').toLowerCase() == 'google';
    final googleHint = widget.user.phone.trim().isEmpty
        ? 'Your name comes from your Google account. Add a mobile number so the arena can reach you.'
        : 'These details come from your Google account. You can update them for this booking.';
    return Form(
      key: cubit.formKey,
      child: SingleChildScrollView(
        keyboardDismissBehavior: .onDrag,
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Text(
              google ? googleHint : 'The arena uses these details to reach you about this booking. You can update them before you review.',
              style: context.textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            16.h,
            AppTextField(
              label: 'Name',
              controller: cubit.nameController,
              icon: Icons.person_outline_rounded,
              hint: 'Your name',
              validator: bookingNameIssue,
            ),
            14.h,
            AppPhoneField(
              controller: cubit.phoneController,
              country: _country,
              label: 'Mobile number',
              validator: bookingNationalPhoneIssue,
              onCountryChanged: (country) {
                setState(() => _country = country);
                cubit.setContactCountry(country);
              },
            ),
          ],
        ),
      ),
    );
  }
}
