import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_loading_handler.dart';
import '../cubit/booking_cubit.dart';
import '../cubit/booking_state.dart';
import '../widgets/booking_step_header.dart';
import '../widgets/booking_sticky_bar.dart';
import '../widgets/pick_slot_sections.dart';
import '../widgets/pick_slot_shimmer.dart';

/// Court-first slot picker: court, date, consecutive slots, then details.
/// Date/court changes shimmer only the slot grid.
class PickSlotScreen extends StatelessWidget {
  const PickSlotScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: BlocBuilder<BookingCubit, BookingState>(
        builder: (context, state) {
          final venue = state.venue;
          final waitingForCourts =
              state.courts.isEmpty &&
              (state.status.isLoading || state.status.isInitial);
          if (waitingForCourts) {
            return AppLoadingHandler(
              status: state.status.isInitial
                  ? AppLoading.loading
                  : state.status,
              errorMessage: state.errorMessage,
              loading: const PickSlotShimmer(),
              onRetry: venue == null
                  ? null
                  : () => context.read<BookingCubit>().start(
                      venue,
                      preserveEdit: true,
                    ),
              child: const PickSlotShimmer(),
            );
          }
          if (state.status.isError && state.courts.isEmpty) {
            return AppLoadingHandler(
              status: AppLoading.error,
              errorMessage: state.errorMessage,
              onRetry: venue == null
                  ? null
                  : () => context.read<BookingCubit>().start(
                      venue,
                      preserveEdit: true,
                    ),
              child: const SizedBox.shrink(),
            );
          }
          if (venue == null) return const SizedBox.shrink();
          return Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: PickSlotHeroHeader(
                        venue: venue,
                        onBack: () {
                          AppHaptics.selection();
                          context.pop();
                        },
                      ),
                    ),
                    SliverPadding(
                      padding: const .fromLTRB(
                        AppSizes.pagePadding,
                        18,
                        AppSizes.pagePadding,
                        28,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: .start,
                          children: [
                            if (!state.isEditing) ...[
                              BookingStepProgress(
                                step: 1,
                                caption: 'Step 1 of 3 · Choose a slot',
                              ),
                              AppSizes.spaceLg.h,
                            ],
                            PickSlotVenueIntro(state: state),
                            AppSizes.spaceLg.h,
                            PickSlotCourtPicker(state: state),
                            AppSizes.spaceLg.h,
                            PickSlotDatePicker(state: state),
                            AppSizes.spaceLg.h,
                            PickSlotGrid(state: state),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              BookingStickyBar(
                enabled: state.canContinue,
                meta: state.canContinue
                    ? '${state.selectedCourt?.name} · ${state.summaryLine}'
                    : null,
                total: state.canContinue ? state.total : null,
                ctaLabel: 'Continue',
                onPressed: () {
                  AppHaptics.medium();
                  context.push(
                    state.isEditing
                        ? AppRoutes.checkout
                        : AppRoutes.bookingDetails,
                  );
                },
              ),
            ],
          );
        },
      ),
    ).annotatedRegion(.dark);
  }
}
