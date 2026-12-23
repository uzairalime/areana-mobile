import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet_handle.dart';
import '../../../core/widgets/app_text_field.dart';
import '../model/user_booking.dart';

Future<String?> showBookingDisputeSheet(
  BuildContext context, {
  required UserBooking booking,
}) {
  AppHaptics.light();
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.scrim,
    isScrollControlled: true,
    builder: (sheetContext) {
      return _DisputeSheetBody(booking: booking);
    },
  );
}

class _DisputeSheetBody extends StatefulWidget {
  const _DisputeSheetBody({required this.booking});

  final UserBooking booking;

  @override
  State<_DisputeSheetBody> createState() => _DisputeSheetBodyState();
}

class _DisputeSheetBodyState extends State<_DisputeSheetBody> {
  final _reasonController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reasonController.text.trim();
    if (reason.length < 8) {
      setState(
        () => _error = 'Please describe what happened in a bit more detail.',
      );
      return;
    }
    AppHaptics.medium();
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            12,
            24,
            28 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: .min,
            children: [
              const AppSheetHandle(),
              22.h,
              Text(
                'Raise a dispute',
                textAlign: .center,
                style: context.textTheme.headlineMedium?.copyWith(
                  fontSize: 22,
                  fontWeight: .w800,
                  letterSpacing: -0.4,
                ),
              ),
              8.h,
              Text(
                'Tell us what went wrong with ${widget.booking.venueName}. Sportivo admin reviews every dispute.',
                textAlign: .center,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              16.h,
              AppTextField(
                controller: _reasonController,
                label: 'What happened?',
                icon: Icons.flag_outlined,
                hint: 'The turf was locked when we arrived',
              ),
              if (_error != null) ...[
                8.h,
                Text(
                  _error!,
                  style: context.textTheme.labelMedium?.copyWith(
                    color: AppColors.error,
                    fontWeight: .w600,
                  ),
                ),
              ],
              20.h,
              AppButton(label: 'Submit dispute', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
