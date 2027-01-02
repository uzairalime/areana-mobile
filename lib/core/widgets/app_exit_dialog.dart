import 'package:material_ui/material_ui.dart';

import '../consts/app_colors.dart';
import '../consts/app_strings.dart';
import '../extensions/extensions.dart';
import '../utils/app_haptics.dart';
import 'app_button.dart';

/// Confirms leaving the app. Returns `true` only when the user chooses Exit.
Future<bool> showAppExitDialog(BuildContext context) async {
  AppHaptics.light();
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: AppStrings.exitAppTitle,
    barrierColor: AppColors.scrim,
    transitionDuration: const Duration(milliseconds: 400),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return const _ExitAppDialog();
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

class _ExitAppDialog extends StatelessWidget {
  const _ExitAppDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const .fromLTRB(20, 24, 20, 8),
      contentPadding: const .symmetric(horizontal: 20, vertical: 8),
      actionsPadding: const .fromLTRB(16, 8, 16, 16),
      title: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.logout_rounded,
              color: AppColors.primary,
              size: 26,
            ),
          ),
          16.h,
          Text(
            AppStrings.exitAppTitle,
            textAlign: .center,
            style: context.textTheme.titleLarge?.copyWith(
              fontWeight: .w800,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
      content: Text(
        AppStrings.exitAppMessage,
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
              child: AppButton.outlined(
                label: AppStrings.stayInApp,
                minimumSize: const Size.fromHeight(48),
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
            10.w,
            Expanded(
              child: AppButton(
                label: AppStrings.exitApp,
                showArrow: false,
                minimumSize: const Size.fromHeight(48),
                onPressed: () {
                  AppHaptics.medium();
                  Navigator.of(context).pop(true);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
