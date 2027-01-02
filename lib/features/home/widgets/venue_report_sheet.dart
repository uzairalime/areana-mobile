import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/l10n/app_copy.dart';
import '../../../core/router/app_router.dart';
import '../../../core/services/locator.dart';
import '../../../core/services/session_cubit.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_sheet_handle.dart';
import '../../../core/widgets/app_text_field.dart';
import '../cubit/home_repository.dart';

const _categories = <(String, String, String)>[
  ('fake_listing', 'Fake or misleading listing', 'جعلی یا گمراہ کن لسٹنگ'),
  ('wrong_info', 'Wrong info — prices, timings, photos', 'غلط معلومات — قیمت، وقت، تصاویر'),
  ('closed', "Closed or doesn't exist", 'بند ہے یا موجود نہیں'),
  ('misconduct', 'Staff misconduct', 'عملے کی بدتمیزی'),
  ('unsafe', 'Unsafe conditions', 'غیر محفوظ حالات'),
  ('other', 'Something else', 'کچھ اور'),
];

Future<void> showVenueReportSheet(
  BuildContext context, {
  required String venueId,
  required String venueName,
}) async {
  if (!getIt<SessionCubit>().state.isAuthenticated) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppCopy.t('Sign in to report this arena.', 'رپورٹ کے لیے سائن ان کریں۔')),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }
  AppHaptics.light();
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.scrim,
    isScrollControlled: true,
    builder: (_) => _VenueReportSheet(venueId: venueId, venueName: venueName),
  );
}

class VenueArenaHelpRow extends StatelessWidget {
  const VenueArenaHelpRow({
    super.key,
    required this.venueId,
    required this.venueName,
  });

  final String venueId;
  final String venueName;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AppButton.outlined(
            label: AppCopy.reportArena,
            onPressed: () => showVenueReportSheet(
              context,
              venueId: venueId,
              venueName: venueName,
            ),
          ),
        ),
        10.w,
        Expanded(
          child: AppButton.outlined(
            label: AppCopy.supportArena,
            onPressed: () {
              AppHaptics.selection();
              context.push(
                '${AppRoutes.helpSupport}?venue=${Uri.encodeQueryComponent(venueName)}',
              );
            },
          ),
        ),
      ],
    );
  }
}

class _VenueReportSheet extends StatefulWidget {
  const _VenueReportSheet({required this.venueId, required this.venueName});

  final String venueId;
  final String venueName;

  @override
  State<_VenueReportSheet> createState() => _VenueReportSheetState();
}

class _VenueReportSheetState extends State<_VenueReportSheet> {
  final _details = TextEditingController();
  var _category = 'fake_listing';
  var _busy = false;
  var _loadingMine = true;
  String? _error;
  String? _mineStatus;

  bool get _outstanding => _mineStatus == 'open' || _mineStatus == 'reviewed';

  @override
  void initState() {
    super.initState();
    _loadMine();
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _loadMine() async {
    final result = await getIt<HomeRepository>().myVenueReport(widget.venueId);
    if (!mounted) return;
    result.when(
      success: (mine) {
        setState(() {
          _mineStatus = mine;
          _loadingMine = false;
        });
      },
      failure: (_) {
        setState(() => _loadingMine = false);
      },
    );
  }

  Future<void> _submit() async {
    final details = _details.text.trim();
    if (_category == 'other' && details.length < 10) {
      setState(() {
        _error = AppCopy.t(
          'Add at least 10 characters so the team can act on this.',
          'کم از کم 10 حروف لکھیں تاکہ ٹیم کارروائی کر سکے۔',
        );
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await getIt<HomeRepository>().reportVenue(
      venueId: widget.venueId,
      category: _category,
      details: details.isEmpty ? null : details,
    );
    if (!mounted) return;
    result.when(
      success: (_) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppCopy.reportSent),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      failure: (error) {
        setState(() {
          _busy = false;
          _error = error.message;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            12,
            24,
            28 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: _loadingMine
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              : Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .start,
                  children: [
                    const AppSheetHandle(),
                    18.h,
                    Text(
                      AppCopy.reportArena,
                      style: context.textTheme.headlineMedium?.copyWith(
                        fontSize: 22,
                        fontWeight: .w800,
                      ),
                    ),
                    6.h,
                    Text(
                      widget.venueName,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    16.h,
                    if (_outstanding)
                      Text(
                        AppCopy.t(
                          'You already have an open report for this arena.',
                          'اس arena کے لیے آپ کی رپورٹ پہلے سے کھلی ہے۔',
                        ),
                        style: context.textTheme.bodyMedium,
                      )
                    else ...[
                      for (final item in _categories)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            _category == item.$1
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: _category == item.$1
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          title: Text(AppCopy.t(item.$2, item.$3)),
                          onTap: _busy
                              ? null
                              : () => setState(() => _category = item.$1),
                        ),
                      AppTextField(
                        controller: _details,
                        label: AppCopy.t('Details', 'تفصیل'),
                        hint: AppCopy.t('Optional, except for Something else', 'اختیاری، سوائے کچھ اور کے'),
                        maxLines: 3,
                      ),
                      if (_error != null) ...[
                        8.h,
                        Text(
                          _error!,
                          style: context.textTheme.bodySmall?.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ],
                      16.h,
                      AppButton(
                        label: AppCopy.t('Send report', 'رپورٹ بھیجیں'),
                        loading: _busy,
                        onPressed: _busy ? null : _submit,
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}
