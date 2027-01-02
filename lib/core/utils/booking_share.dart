import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../deep_link/deep_link_uri.dart';

/// Opens the system share sheet for a booking invite. A zero origin
/// makes iOS reject the sheet, so the call always passes a real rectangle.
Future<void> shareBookingInvite(
  BuildContext context, {
  required String shareCode,
  String joinUrl = '',
  String venueName = '',
}) async {
  final text = bookingJoinShareText(
    shareCode: shareCode,
    joinUrl: joinUrl,
    venueName: venueName,
  );
  final origin = shareOrigin(context);
  try {
    await Share.share(text, sharePositionOrigin: origin);
  } on MissingPluginException {
    if (!context.mounted) return;
    await copyShareText(context, text, copiedMessage: 'Invite link copied');
  } catch (_) {
    if (!context.mounted) return;
    await copyShareText(context, text, copiedMessage: 'Invite link copied');
  }
}

Future<void> copyShareCode(BuildContext context, String shareCode) async {
  await Clipboard.setData(ClipboardData(text: shareCode));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('Share code copied')));
}

Future<void> copyShareText(
  BuildContext context,
  String text, {
  required String copiedMessage,
}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(copiedMessage)));
}

Rect shareOrigin(BuildContext context) {
  final box = context.findRenderObject();
  if (box is RenderBox && box.hasSize && box.size.longestSide > 0) {
    return box.localToGlobal(Offset.zero) & box.size;
  }
  final size = MediaQuery.sizeOf(context);
  return Rect.fromCenter(
    center: Offset(size.width / 2, size.height / 2),
    width: 2,
    height: 2,
  );
}
