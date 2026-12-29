import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import 'firebase_telemetry.dart';
import 'session_state.dart';

/// Firebase Crashlytics calls. Tests inject a fake so the plugin is never touched.
abstract class CrashlyticsHost {
  Future<void> setCollectionEnabled(bool enabled);
  Future<void> setUserId(String id);
  Future<void> setCustomKey(String key, Object value);
  Future<void> recordFlutterFatalError(FlutterErrorDetails details);
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
  });
}

class FirebaseCrashlyticsHost implements CrashlyticsHost {
  FirebaseCrashlyticsHost({this.crashlytics});

  final FirebaseCrashlytics? crashlytics;

  /// Resolved on first use so GetIt can construct this host before
  /// [Firebase.initializeApp].
  FirebaseCrashlytics get _client =>
      crashlytics ?? FirebaseCrashlytics.instance;

  @override
  Future<void> setCollectionEnabled(bool enabled) {
    return _client.setCrashlyticsCollectionEnabled(enabled);
  }

  @override
  Future<void> setUserId(String id) {
    return _client.setUserIdentifier(id);
  }

  @override
  Future<void> setCustomKey(String key, Object value) {
    return _client.setCustomKey(key, value);
  }

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) {
    return _client.recordFlutterFatalError(details);
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
  }) {
    return _client.recordError(error, stack, fatal: fatal);
  }
}

/// Production crash and non-fatal reporting. User id only; no email or phone.
class CrashlyticsService {
  CrashlyticsService({CrashlyticsHost? host, bool? collectionEnabled})
    : _host = host ?? FirebaseCrashlyticsHost(),
      _collectionEnabled = collectionEnabled ?? firebaseTelemetryEnabled();

  final CrashlyticsHost _host;
  final bool _collectionEnabled;

  var _started = false;

  bool get collectionEnabled => _collectionEnabled;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await _host.setCollectionEnabled(_collectionEnabled);
    await _host.setCustomKey('flavor', AppConfig.flavor);
    await syncSession(const SessionState());
  }

  void installErrorHandlers() {
    if (!_collectionEnabled) return;
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      _host.recordFlutterFatalError(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      _host.recordError(error, stack, fatal: true);
      return true;
    };
  }

  Future<void> syncSession(SessionState session) async {
    if (!_collectionEnabled) return;
    final id = session.isAuthenticated ? session.user!.id.trim() : '';
    await _host.setUserId(id);
    await _host.setCustomKey('auth', id.isEmpty ? 'guest' : 'signed_in');
  }

  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
  }) async {
    if (!_collectionEnabled) return;
    await _host.recordError(error, stack, fatal: fatal);
  }
}
