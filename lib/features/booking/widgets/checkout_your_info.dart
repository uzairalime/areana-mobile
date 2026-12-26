import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/models/country_dial_code.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_phone_field.dart';
import '../../auth/model/user_model.dart';
import '../model/booking_contact.dart';

class CheckoutYourInfoCard extends StatefulWidget {
  const CheckoutYourInfoCard({super.key, required this.user});

  final UserModel user;

  @override
  State<CheckoutYourInfoCard> createState() => CheckoutYourInfoCardState();
}

class CheckoutYourInfoCardState extends State<CheckoutYourInfoCard> {
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late CountryDialCode _country;
  String? error;

  @override
  void initState() {
    super.initState();
    _country = CountryDialCode.fromPhone(widget.user.phone);
    _name = TextEditingController(text: widget.user.name);
    _phone = TextEditingController(
      text: CountryDialCode.nationalNumber(widget.user.phone, _country),
    );
  }

  @override
  void didUpdateWidget(CheckoutYourInfoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      _country = CountryDialCode.fromPhone(widget.user.phone);
      _name.text = widget.user.name;
      _phone.text = CountryDialCode.nationalNumber(widget.user.phone, _country);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  String get name => _name.text.trim();

  String get phone => _country.compose(_phone.text);

  bool validate() {
    final issue = bookingContactIssue(name, phone);
    setState(() => error = issue);
    return issue == null;
  }

  @override
  Widget build(BuildContext context) {
    final google = (widget.user.provider ?? '').toLowerCase() == 'google';
    final googleHint = widget.user.phone.trim().isEmpty
        ? 'Your name comes from your Google account. Add a mobile number so the arena can reach you.'
        : 'These details come from your Google account. You can edit them before you confirm.';
    return AppCard(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            'Your info',
            style: context.textTheme.titleSmall?.copyWith(
              fontWeight: .w800,
              fontSize: 16,
            ),
          ),
          4.h,
          Text(
            google
                ? googleHint
                : 'The arena uses these details to reach you about this booking. You can edit them before you confirm.',
            style: context.textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          12.h,
          Text(
            'Name',
            style: context.textTheme.labelLarge?.copyWith(fontWeight: .w700),
          ),
          6.h,
          TextField(
            controller: _name,
            textCapitalization: .words,
            textInputAction: .next,
            decoration: const InputDecoration(
              hintText: 'Your name',
              isDense: true,
            ),
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
          ),
          12.h,
          AppPhoneField(
            controller: _phone,
            country: _country,
            label: 'Mobile number',
            onCountryChanged: (country) => setState(() => _country = country),
          ),
          if (error != null) ...[
            8.h,
            Text(
              error!,
              style: context.textTheme.bodySmall?.copyWith(
                color: AppColors.error,
                fontWeight: .w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
