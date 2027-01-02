import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_icons.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/utils/app_haptics.dart';

/// Shared booking chrome: back, title, and a 3-step progress track.
class BookingStepHeader extends StatelessWidget {
  const BookingStepHeader({
    super.key,
    required this.title,
    required this.step,
    required this.onBack,
    this.total = 3,
    this.stepLabel,
  });

  final String title;
  final int step;
  final int total;
  final String? stepLabel;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.outline)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const .fromLTRB(8, 4, AppSizes.pagePadding, 10),
          child: Column(
            children: [
              SizedBox(
                height: 56,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Column(
                      mainAxisAlignment: .center,
                      children: [
                        Text(
                          title,
                          textAlign: .center,
                          maxLines: 1,
                          overflow: .ellipsis,
                          style: context.textTheme.titleLarge?.copyWith(
                            fontWeight: .w800,
                            fontSize: 20,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          stepLabel ?? 'Step $step of $total',
                          style: context.textTheme.labelMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: .w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () {
                          AppHaptics.selection();
                          onBack();
                        },
                        visualDensity: .compact,
                        icon: const Icon(AppIcons.back, size: 16),
                      ),
                    ),
                  ],
                ),
              ),
              8.h,
              BookingStepProgress(step: step, total: total),
            ],
          ),
        ),
      ),
    );
  }
}

class BookingStepProgress extends StatelessWidget {
  const BookingStepProgress({
    super.key,
    required this.step,
    this.total = 3,
    this.caption,
  });

  final int step;
  final int total;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        if (caption != null) ...[
          Text(
            caption!,
            style: context.textTheme.labelMedium?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: .w700,
              fontSize: 12,
            ),
          ),
          8.h,
        ],
        Row(
          children: [
            for (var i = 1; i <= total; i++) ...[
              if (i > 1) 6.w,
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  height: 4,
                  decoration: BoxDecoration(
                    color: i <= step ? AppColors.primary : AppColors.track,
                    borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
