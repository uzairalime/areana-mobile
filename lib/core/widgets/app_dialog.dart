import 'package:material_ui/material_ui.dart';

import '../consts/app_colors.dart';

/// Shared scale/fade dialog used by delete-account and guest auth.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String barrierLabel = 'Dialog',
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: barrierLabel,
    barrierColor: AppColors.scrim,
    transitionDuration: const Duration(milliseconds: 400),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      return builder(dialogContext);
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          child: child,
        ),
      );
    },
  );
}
