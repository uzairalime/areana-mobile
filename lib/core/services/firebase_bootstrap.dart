import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'analytics_service.dart';
import 'crashlytics_service.dart';

/// Starts Firebase before the first frame so Crashlytics can catch startup errors.
Future<bool> bootstrapFirebase({
  required CrashlyticsService crashlytics,
  required AnalyticsService analytics,
}) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (error, stack) {
    debugPrint('Firebase not configured: $error\n$stack');
    return false;
  }
  await crashlytics.start();
  crashlytics.installErrorHandlers();
  await analytics.start();
  return true;
}
