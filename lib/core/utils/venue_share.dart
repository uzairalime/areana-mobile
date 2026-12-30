import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../deep_link/deep_link_uri.dart';

/// Opens the system share sheet for a venue. A zero origin makes iOS
/// reject the sheet, so the call always passes a real rectangle.
Future<void> shareVenue(
  BuildContext context, {
  required String name,
  required String location,
  required String venueId,
  String? slug,
}) async {
  final key = (slug ?? '').trim().isNotEmpty ? slug!.trim() : venueId;
  final text = venueShareText(name: name, location: location, venueId: key);
  final subject = name.trim();
  final origin = _shareOrigin(context);
  try {
    await Share.share(
      text,
      subject: subject.isEmpty ? null : subject,
      sharePositionOrigin: origin,
    );
  } on MissingPluginException {
    if (!context.mounted) return;
    await _copy(context, text);
  } catch (_) {
    if (!context.mounted) return;
    await _copy(context, text);
  }
}

Rect _shareOrigin(BuildContext context) {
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

Future<void> _copy(BuildContext context, String text) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(const SnackBar(content: Text('Venue details copied')));
}
