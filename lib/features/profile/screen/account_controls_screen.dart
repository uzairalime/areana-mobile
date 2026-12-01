import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/extensions/extensions.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/profile_state.dart';
import '../widgets/profile_menu_tile.dart';
import '../widgets/profile_subpage_scaffold.dart';

class AccountControlsScreen extends StatelessWidget {
  const AccountControlsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        final user = state.user;
        return ProfileSubpageScaffold(
          title: 'Account controls',
          body: ListView(
            padding: const .fromLTRB(20, 8, 20, 28),
            children: [
              const ProfileSectionTitle('Sign-in and security'),
              10.h,
              ProfileMenuCard(
                children: [
                  ProfileMenuTile(
                    icon: Icons.mail_outline,
                    label: 'Email',
                    trailing: user?.emailVerified == true
                        ? 'Verified'
                        : 'Pending',
                    onTap: () {},
                  ),
                  ProfileMenuTile(
                    icon: Icons.phone_outlined,
                    label: 'Phone number',
                    trailing: user?.phoneVerified == true
                        ? 'Verified'
                        : 'Pending',
                    onTap: () {},
                  ),
                  ProfileMenuTile(
                    icon: Icons.link_rounded,
                    label: 'Linked accounts',
                    trailing: switch (user?.provider) {
                      'google' => 'Google',
                      'apple' => 'Apple',
                      _ => null,
                    },
                    onTap: () {},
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
