import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/utils/money_format.dart';
import '../../../core/widgets/app_card.dart';
import '../cubit/booking_state.dart';

/// Compact slot recap so step 2 still shows what is being booked.
class BookingDetailsRecap extends StatelessWidget {
  const BookingDetailsRecap({super.key, required this.state});

  final BookingState state;

  @override
  Widget build(BuildContext context) {
    final venue = state.venue;
    final court = state.selectedCourt;
    if (venue == null || court == null) return const SizedBox.shrink();
    return AppCard(
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.event_available_outlined,
                color: AppColors.primary,
              ),
            ),
          ),
          12.w,
          Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                venue.name,
                maxLines: 1,
                overflow: .ellipsis,
                style: context.textTheme.titleSmall?.copyWith(
                  fontWeight: .w800,
                  fontSize: 15,
                ),
              ),
              2.h,
              Text(
                '${court.name} · ${state.summaryLine}',
                maxLines: 1,
                overflow: .ellipsis,
                style: context.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
            ],
          ).expand(),
          8.w,
          Text(
            MoneyFormat.pkr(state.total),
            style: context.textTheme.titleSmall?.copyWith(fontWeight: .w800),
          ),
        ],
      ),
    );
  }
}
