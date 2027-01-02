import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/utils/app_haptics.dart';
import 'model/legal_doc.dart';

/// Opens the public legal page in the system browser.
Future<void> openLegalPage(BuildContext context, LegalDocType type) async {
  AppHaptics.selection();
  final opened = await launchUrl(
    Uri.parse(type.webUrl),
    mode: LaunchMode.externalApplication,
  );
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Could not open ${type.title}'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
