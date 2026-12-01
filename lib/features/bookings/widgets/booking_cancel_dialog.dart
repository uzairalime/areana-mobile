import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/utils/app_haptics.dart';
import '../model/user_booking.dart';

/// Same confirm dialog as the rest of the app: centered card, fade and scale.
Future<bool> showBookingCancelDialog(
  BuildContext context, {
  required UserBooking booking,
}) async {
  AppHaptics.light();
  final result = await showGeneralDialog<bool>(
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
  return result ?? false;
}

class _CancelBookingDialog extends StatelessWidget {
  const _CancelBookingDialog({required this.booking});

  final UserBooking booking;

  @override
  Widget build(BuildContext context) {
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
      content: Text(
        'Cancel ${booking.code} at ${booking.venueName} '
        '(${booking.displayDate}, ${booking.timeLabel})? '
        'Free cancellation applies up to 2 hours before the slot.',
        textAlign: .center,
        style: context.textTheme.bodyMedium?.copyWith(
          color: AppColors.textSecondary,
          height: 1.45,
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: AppColors.text,
                  side: const BorderSide(color: AppColors.border),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'Keep booking',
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
                onPressed: () {
                  AppHaptics.medium();
                  Navigator.of(context).pop(true);
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: AppColors.error,
                  foregroundColor: AppColors.onError,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'Cancel booking',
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
