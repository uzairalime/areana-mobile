import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'analytics_service.dart';
import 'crashlytics_service.dart';
import 'locator.dart';

/// Starts Firebase before the first frame so Crashlytics can catch startup errors.
///
/// Services are resolved only after [Firebase.initializeApp], because the
/// Crashlytics and Analytics plugins require a default Firebase app.
Future<bool> bootstrapFirebase() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (error, stack) {
    debugPrint('Firebase not configured: $error\n$stack');
    return false;
  }
  try {
    final crashlytics = getIt<CrashlyticsService>();
    final analytics = getIt<AnalyticsService>();
    await crashlytics.start();
    crashlytics.installErrorHandlers();
    await analytics.start();
  } catch (error, stack) {
    debugPrint('Firebase telemetry failed: $error\n$stack');
  }
  return true;
}
