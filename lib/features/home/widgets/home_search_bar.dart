import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/widgets/filter_icon_button.dart';

class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({
    super.key,
    required this.onSearchTap,
    required this.onFilter,
    this.filterCount = 0,
    this.hint = 'Search venue, sport or area',
  });

  final VoidCallback onSearchTap;
  final VoidCallback onFilter;
  final int filterCount;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          height: AppSizes.searchHeight,
          child: Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSizes.radiusMd),
            child: InkWell(
              onTap: onSearchTap,
              borderRadius: BorderRadius.circular(AppSizes.radiusMd),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMd),
                  border: Border.all(color: AppColors.outline),
                ),
                child: Row(
                  children: [
                    14.w,
                    const Icon(
                      Icons.search_rounded,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    10.w,
                    Text(
                      hint,
                      style: context.textTheme.titleSmall?.copyWith(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ).expand(),
                  ],
                ),
              ),
            ),
          ),
        ).expand(),
        10.w,
        FilterIconButton(onTap: onFilter, count: filterCount),
      ],
    );
  }
}
