import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/consts/app_sizes.dart';
import '../../../core/enums/app_loading.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/media_slider/cache_image.dart';
import '../../../core/media_slider/muted_loop_video.dart';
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
  const HelpSupportScreen({super.key, this.venueName});

  final String? venueName;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SupportCubit(getIt<SupportRepository>())..load(),
      child: _HelpSupportBody(venueName: venueName),
    );
  }
}

class _HelpSupportBody extends StatelessWidget {
  const _HelpSupportBody({this.venueName});

  final String? venueName;

  Future<void> _openCreate(BuildContext context) async {
    AppHaptics.selection();
    final cubit = context.read<SupportCubit>();
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: _CreateTicketPage(venueName: venueName),
        ),
      ),
    );
    if (created != true || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Ticket submitted. We will update its status here.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openTicket(BuildContext context, SupportTicket ticket) {
    AppHaptics.selection();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _TicketDetailPage(ticket: ticket),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SupportCubit, SupportState>(
      builder: (context, state) {
        return ProfileSubpageScaffold(
          title: 'Help and support',
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openCreate(context),
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
            elevation: 2,
            shape: const StadiumBorder(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('New ticket'),
          ),
          body: AppLoadingHandler(
            status: state.status,
            errorMessage: state.errorMessage,
            onRetry: context.read<SupportCubit>().load,
            child: state.tickets.isEmpty
                ? const _EmptyTickets()
                : ListView.separated(
                    padding: const .fromLTRB(20, 8, 20, 96),
                    itemCount: state.tickets.length,
                    separatorBuilder: (_, _) => 12.h,
                    itemBuilder: (context, index) {
                      final ticket = state.tickets[index];
                      return _TicketTile(
                        ticket: ticket,
                        onTap: () => _openTicket(context, ticket),
                      );
                    },
                  ),
          ),
        );
      },
    );
  }
}

class _EmptyTickets extends StatelessWidget {
  const _EmptyTickets();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const .symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: .min,
          children: [
            const Icon(
              Icons.confirmation_number_outlined,
              size: 36,
              color: AppColors.textSecondary,
            ),
            12.h,
            Text(
              'No tickets yet',
              textAlign: .center,
              style: context.textTheme.titleMedium?.copyWith(fontWeight: .w800),
            ),
            6.h,
            Text(
              'Tap New ticket to tell us what happened. Each ticket and its status will show here.',
              textAlign: .center,
              style: context.textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketTile extends StatelessWidget {
  const _TicketTile({required this.ticket, required this.onTap});

  final SupportTicket ticket;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSizes.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusLg),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.radiusLg),
            border: Border.all(color: AppColors.outline),
          ),
          child: Padding(
            padding: const .all(14),
            child: Row(
              children: [
                Expanded(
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
                          _StatusChip(status: ticket.status),
                        ],
                      ),
                      6.h,
                      Text(
                        ticket.description,
                        maxLines: 1,
                        overflow: .ellipsis,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      6.h,
                      Text(
                        PlayerDateFormat.card(ticket.createdAt.toLocal()),
                        style: context.textTheme.labelMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                8.w,
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TicketDetailPage extends StatelessWidget {
  const _TicketDetailPage({required this.ticket});

  final SupportTicket ticket;

  @override
  Widget build(BuildContext context) {
    final attachment = ticket.attachmentUrl?.trim() ?? '';
    return ProfileSubpageScaffold(
      title: 'Ticket',
      body: ListView(
        padding: const .fromLTRB(20, 8, 20, 28),
        children: [
          Row(
            children: [
              Text(
                'Status',
                style: context.textTheme.titleSmall?.copyWith(
                  fontWeight: .w800,
                ),
              ).expand(),
              _StatusChip(status: ticket.status),
            ],
          ),
          16.h,
          _DetailBlock(label: 'Type', value: ticket.typeLabel),
          14.h,
          _DetailBlock(
            label: 'Opened',
            value: PlayerDateFormat.card(ticket.createdAt.toLocal()),
          ),
          14.h,
          _DetailBlock(label: 'Description', value: ticket.description),
          if ((ticket.adminNote ?? '').trim().isNotEmpty) ...[
            14.h,
            _DetailBlock(label: 'Sportivo note', value: ticket.adminNote!.trim()),
          ],
          if (attachment.isNotEmpty) ...[
            18.h,
            Text(
              'Photo',
              style: context.textTheme.labelMedium?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: .w700,
              ),
            ),
            8.h,
            ClipRRect(
              borderRadius: BorderRadius.circular(AppSizes.radiusLg),
              child: CacheImage(
                url: resolveMediaUrl(attachment),
                height: 220,
                width: double.infinity,
                memCacheWidth: 900,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailBlock extends StatelessWidget {
  const _DetailBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        Text(
          label,
          style: context.textTheme.labelMedium?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: .w700,
          ),
        ),
        4.h,
        Text(value, style: context.textTheme.bodyLarge?.copyWith(height: 1.4)),
      ],
    );
  }
}

class _CreateTicketPage extends StatefulWidget {
  const _CreateTicketPage({this.venueName});

  final String? venueName;

  @override
  State<_CreateTicketPage> createState() => _CreateTicketPageState();
}

class _CreateTicketPageState extends State<_CreateTicketPage> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  late var _type = (widget.venueName ?? '').trim().isEmpty
      ? SupportTicketType.values.first
      : SupportTicketType.values.firstWhere((type) => type.value == 'venue');

  @override
  void initState() {
    super.initState();
    final venue = widget.venueName?.trim() ?? '';
    if (venue.isNotEmpty) {
      _description.text = 'Arena: $venue\n';
    }
  }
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
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SupportCubit, SupportState>(
      buildWhen: (previous, current) =>
          previous.submitStatus != current.submitStatus ||
          previous.errorMessage != current.errorMessage,
      builder: (context, state) {
        final submitting = state.submitStatus == AppLoading.loading;
        return ProfileSubpageScaffold(
          title: 'New ticket',
          body: ListView(
            padding: const .fromLTRB(20, 8, 20, 28),
            children: [
              Text(
                'Choose a type, describe the issue, and attach a photo if it helps.',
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
            ],
          ),
        );
      },
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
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
    final label = switch (status) {
      'in_progress' => 'In progress',
      'resolved' => 'Resolved',
      'closed' => 'Closed',
      _ => 'Open',
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 10, vertical: 4),
        child: Text(
          label,
          style: context.textTheme.labelSmall?.copyWith(
            color: foreground,
            fontWeight: .w800,
          ),
        ),
      ),
    );
  }
}
