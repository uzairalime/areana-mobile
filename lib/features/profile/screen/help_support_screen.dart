import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/services/locator.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/player_date_format.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_loading_handler.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../support/cubit/support_cubit.dart';
import '../../support/cubit/support_repository.dart';
import '../../support/cubit/support_state.dart';
import '../../support/model/support_ticket.dart';
import '../widgets/profile_subpage_scaffold.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SupportCubit(getIt<SupportRepository>())..load(),
      child: const _HelpSupportBody(),
    );
  }
}

class _HelpSupportBody extends StatefulWidget {
  const _HelpSupportBody();

  @override
  State<_HelpSupportBody> createState() => _HelpSupportBodyState();
}

class _HelpSupportBodyState extends State<_HelpSupportBody> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  var _type = SupportTicketType.values.first;
  String? _photoPath;
  String? _photoName;

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  Future<void> _attach() async {
    AppHaptics.selection();
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;
    setState(() {
      _photoPath = file.path;
      _photoName = file.name;
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    AppHaptics.selection();
    final ok = await context.read<SupportCubit>().submit(
      type: _type.value,
      description: _description.text.trim(),
      imagePath: _photoPath,
    );
    if (!ok || !mounted) return;
    _description.clear();
    setState(() {
      _photoPath = null;
      _photoName = null;
      _type = SupportTicketType.values.first;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ticket submitted. We will update its status here.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SupportCubit, SupportState>(
      builder: (context, state) {
        final submitting = state.submitStatus == AppLoading.loading;
        return ProfileSubpageScaffold(
          title: 'Help and support',
          body: AppLoadingHandler(
            status: state.status,
            errorMessage: state.errorMessage,
            onRetry: context.read<SupportCubit>().load,
            child: ListView(
              padding: const .fromLTRB(20, 8, 20, 28),
              children: [
                Text(
                  'Create a ticket',
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: .w800,
                  ),
                ),
                6.h,
                Text(
                  'Choose a type, describe the issue, and attach a photo if it helps. You can follow the status below.',
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                16.h,
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      Text(
                        'Type',
                        style: context.textTheme.labelMedium?.copyWith(
                          color: AppColors.textBody,
                          fontWeight: .w700,
                        ),
                      ),
                      6.h,
                      DropdownButtonFormField<SupportTicketType>(
                        initialValue: _type,
                        items: [
                          for (final type in SupportTicketType.values)
                            DropdownMenuItem(
                              value: type,
                              child: Text(type.label),
                            ),
                        ],
                        onChanged: submitting
                            ? null
                            : (value) {
                                if (value == null) return;
                                setState(() => _type = value);
                              },
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.category_outlined, size: 20),
                        ),
                      ),
                      AppSizes.spaceMd.h,
                      AppTextField(
                        label: 'Description',
                        controller: _description,
                        hint: 'What happened, and what should we look at?',
                        maxLines: 5,
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.length < 10) {
                            return 'Add a few more details (at least 10 characters)';
                          }
                          return null;
                        },
                      ),
                      14.h,
                      OutlinedButton.icon(
                        onPressed: submitting ? null : _attach,
                        icon: const Icon(Icons.attach_file_rounded, size: 18),
                        label: Text(
                          _photoName == null ? 'Attach a photo' : _photoName!,
                          maxLines: 1,
                          overflow: .ellipsis,
                        ),
                      ),
                      if (_photoPath != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: submitting
                                ? null
                                : () => setState(() {
                                    _photoPath = null;
                                    _photoName = null;
                                  }),
                            child: const Text('Remove photo'),
                          ),
                        ),
                      16.h,
                      AppButton(
                        label: 'Submit ticket',
                        showArrow: false,
                        loading: submitting,
                        onPressed: submitting ? null : _submit,
                      ),
                      if (state.submitStatus == AppLoading.error &&
                          state.errorMessage.isNotEmpty) ...[
                        10.h,
                        Text(
                          state.errorMessage,
                          textAlign: .center,
                          style: context.textTheme.bodySmall?.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                28.h,
                Text(
                  'Your tickets',
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: .w800,
                  ),
                ),
                10.h,
                if (state.tickets.isEmpty)
                  Padding(
                    padding: const .symmetric(vertical: 28),
                    child: Text(
                      'No tickets yet. A new one shows here with its status.',
                      textAlign: .center,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  )
                else
                  for (final ticket in state.tickets) ...[
                    _TicketCard(ticket: ticket),
                    12.h,
                  ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket});

  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (ticket.status) {
      'in_progress' => (
        AppColors.primary.withValues(alpha: 0.12),
        AppColors.primary,
      ),
      'resolved' => (
        AppColors.accent.withValues(alpha: 0.45),
        AppColors.primary,
      ),
      'closed' => (AppColors.outline, AppColors.textSecondary),
      _ => (AppColors.rating.withValues(alpha: 0.18), AppColors.rating),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        border: Border.all(color: AppColors.outline),
      ),
      child: Padding(
        padding: const .all(14),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            Row(
              children: [
                Text(
                  ticket.typeLabel,
                  style: context.textTheme.titleSmall?.copyWith(
                    fontWeight: .w800,
                  ),
                ).expand(),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                  ),
                  child: Padding(
                    padding: const .symmetric(horizontal: 10, vertical: 4),
                    child: Text(
                      ticket.statusLabel,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: foreground,
                        fontWeight: .w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            8.h,
            Text(
              ticket.description,
              style: context.textTheme.bodyMedium?.copyWith(height: 1.35),
            ),
            8.h,
            Text(
              PlayerDateFormat.card(ticket.createdAt.toLocal()),
              style: context.textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
