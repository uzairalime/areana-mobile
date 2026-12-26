import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/utils/app_haptics.dart';
import '../model/cancel_reasons.dart';
import '../model/user_booking.dart';

/// Confirm cancel and collect a reason. Returns the reason, or null if kept.
Future<String?> showBookingCancelDialog(
  BuildContext context, {
  required UserBooking booking,
}) async {
  AppHaptics.light();
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Cancel booking',
    barrierColor: AppColors.scrim,
    transitionDuration: const Duration(milliseconds: 400),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return _CancelBookingDialog(booking: booking);
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          ),
          child: child,
        ),
      );
    },
  );
}

class _CancelBookingDialog extends StatefulWidget {
  const _CancelBookingDialog({required this.booking});

  final UserBooking booking;

  @override
  State<_CancelBookingDialog> createState() => _CancelBookingDialogState();
}

class _CancelBookingDialogState extends State<_CancelBookingDialog> {
  String _option = '';
  final _other = TextEditingController();
  String? _issue;

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  void _submit() {
    final issue = cancelReasonIssue(_option, _other.text);
    if (issue != null) {
      setState(() => _issue = issue);
      return;
    }
    AppHaptics.medium();
    Navigator.of(context).pop(resolvedCancelReason(_option, _other.text));
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const .fromLTRB(20, 22, 20, 10),
      contentPadding: const .symmetric(horizontal: 20, vertical: 12),
      actionsPadding: const .fromLTRB(16, 0, 16, 16),
      title: Text(
        'Cancel booking?',
        textAlign: .center,
        style: context.textTheme.titleLarge?.copyWith(
          fontWeight: .w800,
          letterSpacing: -0.2,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            Text(
              'Cancel ${booking.code} at ${booking.venueName} '
              '(${booking.displayDate}, ${booking.timeLabel})? '
              'Free cancellation applies up to 2 hours before the slot.',
              textAlign: .center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            14.h,
            Text(
              'Why are you cancelling?',
              style: context.textTheme.titleSmall?.copyWith(fontWeight: .w800),
            ),
            8.h,
            for (final option in kCancelReasonOptions) ...[
              _ReasonTile(
                label: option,
                selected: _option == option,
                onTap: () => setState(() {
                  _option = option;
                  _issue = null;
                }),
              ),
              6.h,
            ],
            if (_option == 'Other')
              TextField(
                controller: _other,
                maxLength: 200,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Tell the arena why',
                ),
                onChanged: (_) {
                  if (_issue != null) setState(() => _issue = null);
                },
              ),
            if (_issue != null)
              Text(
                _issue!,
                style: context.textTheme.bodySmall?.copyWith(
                  color: AppColors.error,
                  fontWeight: .w600,
                ),
              ),
          ],
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: AppColors.text,
                  side: const BorderSide(color: AppColors.border),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'Keep',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelLarge?.copyWith(
                    fontWeight: .w700,
                  ),
                ),
              ),
            ),
            10.w,
            Expanded(
              child: FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: AppColors.error,
                  foregroundColor: AppColors.onError,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'Cancel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelLarge?.copyWith(
                    color: AppColors.onError,
                    fontWeight: .w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ReasonTile extends StatelessWidget {
  const _ReasonTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.accentSoft : AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const .symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 18,
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
              8.w,
              Text(
                label,
                style: context.textTheme.bodyMedium?.copyWith(
                  fontWeight: selected ? .w700 : .w500,
                ),
              ).expand(),
            ],
          ),
        ),
      ),
    );
  }
}
