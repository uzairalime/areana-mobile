import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/l10n/app_copy.dart';
import '../../../core/l10n/locale_cubit.dart';
import '../../../core/utils/app_haptics.dart';
import '../widgets/profile_menu_tile.dart';
import '../widgets/profile_subpage_scaffold.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LocaleCubit, Locale>(
      builder: (context, locale) {
        return ProfileSubpageScaffold(
          title: AppCopy.language,
          body: ListView(
            padding: const .fromLTRB(20, 8, 20, 28),
            children: [
              Text(
                AppCopy.languageHint,
                style: context.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              16.h,
              ProfileMenuCard(
                children: [
                  ProfileMenuTile(
                    icon: Icons.language_rounded,
                    label: AppCopy.english,
                    trailing: locale.languageCode == 'en' ? '✓' : null,
                    onTap: () {
                      AppHaptics.selection();
                      context.read<LocaleCubit>().setCode('en');
                    },
                  ),
                  ProfileMenuTile(
                    icon: Icons.translate_rounded,
                    label: AppCopy.urdu,
                    trailing: locale.languageCode == 'ur' ? '✓' : null,
                    onTap: () {
                      AppHaptics.selection();
                      context.read<LocaleCubit>().setCode('ur');
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
