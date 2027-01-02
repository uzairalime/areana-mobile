import 'package:clarity_flutter/clarity_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/services/firebase_bootstrap.dart';
import 'core/l10n/locale_cubit.dart';
import 'core/services/locator.dart';
import 'core/services/session_cubit.dart';
import 'core/utils/android_photo_picker.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  enableAndroidPhotoPicker();
  try {
    final info = await PackageInfo.fromPlatform();
    AppConfig.bindRuntimeApplicationId(info.packageName);
  } catch (error, stack) {
    debugPrint('Package info unavailable: $error\n$stack');
  }
  debugPrint(
    'Flavor=${AppConfig.flavor} API=${AppConfig.apiBaseUrl} '
    'package=${AppConfig.resolvedApplicationId} mock=${AppConfig.useMockApi}',
  );
  setupLocator();
  await bootstrapFirebase();
  await getIt<LocaleCubit>().restore();
  await getIt<SessionCubit>().restore();
  runApp(_withClarity(const App()));
}

Widget _withClarity(Widget app) {
  if (!AppConfig.isClarityEnabled) return app;
  return ClarityWidget(
    app: app,
    clarityConfig: ClarityConfig(
      projectId: AppConfig.clarityProjectId,
      logLevel: LogLevel.None,
    ),
  );
}
