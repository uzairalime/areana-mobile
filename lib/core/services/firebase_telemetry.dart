import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// Production release builds send Analytics and Crashlytics.
/// Development/staging and debug builds stay silent.
bool firebaseTelemetryEnabled({
  String flavor = AppConfig.flavor,
  bool debug = kDebugMode,
}) {
  return flavor == 'production' && !debug;
}
