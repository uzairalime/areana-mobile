import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/extensions/extensions.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/booking_share.dart';
import '../model/areana_booking.dart';

/// Share card on the confirmed screen: tap the code to copy it, tap
/// the card to create a join link and open the system share sheet.
class ConfirmedShareCard extends StatefulWidget {
  const ConfirmedShareCard({
    super.key,
    required this.shareCode,
    this.venueName = '',
    this.createShare,
  });

  final String shareCode;
  final String venueName;

  /// `POST /bookings/:id/share`. Falls back to [shareCode] when this
  /// returns null or is omitted.
  final Future<ShareResult?> Function()? createShare;

  @override
  State<ConfirmedShareCard> createState() => _ConfirmedShareCardState();
}

class _ConfirmedShareCardState extends State<ConfirmedShareCard> {
  var _sharing = false;

  Future<void> _copyCode() async {
    AppHaptics.selection();
    await copyShareCode(context, widget.shareCode);
  }

  Future<void> _shareLink() async {
    if (_sharing) return;
    AppHaptics.selection();
    setState(() => _sharing = true);
    try {
      final share = await widget.createShare?.call();
      if (!mounted) return;
      final code = (share?.shareCode.trim().isNotEmpty ?? false)
          ? share!.shareCode
          : widget.shareCode;
      await shareBookingInvite(
        context,
        shareCode: code,
        joinUrl: share?.joinUrl ?? '',
        venueName: widget.venueName,
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: _sharing ? null : _shareLink,
        borderRadius: BorderRadius.circular(14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.outline),
          ),
          child: Row(
            children: [
              Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    'Share with your squad',
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: .w800,
                    ),
                  ),
                  2.h,
                  Text(
                    'Friends join via /join/${widget.shareCode}',
                    style: context.textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ).expand(),
              GestureDetector(
                onTap: _copyCode,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const .symmetric(horizontal: 4, vertical: 8),
                  child: Text(
                    widget.shareCode,
                    style: context.textTheme.titleSmall?.copyWith(
                      fontWeight: .w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
            ],
          ).paddingAll(14),
        ),
      ),
    );
  }
}
