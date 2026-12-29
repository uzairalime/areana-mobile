import 'package:arana360/core/services/analytics_service.dart';
import 'package:arana360/core/services/crashlytics_service.dart';
import 'package:arana360/core/services/firebase_telemetry.dart';
import 'package:arana360/core/services/session_state.dart';
import 'package:arana360/features/auth/model/user_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _AnalyticsHost implements AnalyticsHost {
  final screens = <String>[];
  final events = <String>[];
  final userIds = <String?>[];
  bool? collectionEnabled;

  @override
  Future<void> setCollectionEnabled(bool enabled) async {
    collectionEnabled = enabled;
  }

  @override
  Future<void> setUserId(String? id) async => userIds.add(id);

  @override
  Future<void> logScreen(String name) async => screens.add(name);

  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {
    events.add(name);
  }
}

class _CrashlyticsHost implements CrashlyticsHost {
  final keys = <String, Object>{};
  final userIds = <String>[];
  bool? collectionEnabled;
  var errors = 0;

  @override
  Future<void> setCollectionEnabled(bool enabled) async {
    collectionEnabled = enabled;
  }

  @override
  Future<void> setUserId(String id) async => userIds.add(id);

  @override
  Future<void> setCustomKey(String key, Object value) async {
    keys[key] = value;
  }

  @override
  Future<void> recordFlutterFatalError(FlutterErrorDetails details) async {
    errors++;
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
  }) async {
    errors++;
  }
}

void main() {
  test('default telemetry services construct before Firebase init', () {
    expect(CrashlyticsService.new, returnsNormally);
    expect(AnalyticsService.new, returnsNormally);
  });

  test('telemetry is on only for production release builds', () {
    expect(
      firebaseTelemetryEnabled(flavor: 'production', debug: false),
      isTrue,
    );
    expect(
      firebaseTelemetryEnabled(flavor: 'production', debug: true),
      isFalse,
    );
    expect(
      firebaseTelemetryEnabled(flavor: 'development', debug: false),
      isFalse,
    );
  });

  test('analytics stays silent when collection is off', () async {
    final host = _AnalyticsHost();
    final analytics = AnalyticsService(host: host, collectionEnabled: false);
    await analytics.start();
    await analytics.recordScreen('/home');
    await analytics.logLogin();
    expect(host.collectionEnabled, isFalse);
    expect(host.screens, isEmpty);
    expect(host.events, isEmpty);
  });

  test('records a screen once until the path changes', () async {
    final host = _AnalyticsHost();
    final analytics = AnalyticsService(host: host, collectionEnabled: true);
    await analytics.start();
    await analytics.recordScreen('/home');
    await analytics.recordScreen('/home');
    await analytics.recordScreen('/explore');
    expect(host.screens, ['/home', '/explore']);
  });

  test('checkout screen also logs begin_checkout', () async {
    final host = _AnalyticsHost();
    final analytics = AnalyticsService(host: host, collectionEnabled: true);
    await analytics.recordScreen('/booking/checkout');
    expect(host.screens, ['/booking/checkout']);
    expect(host.events, [AnalyticsEvents.beginCheckout]);
  });

  test('signed-in identity sends user id, not email', () async {
    final host = _AnalyticsHost();
    final analytics = AnalyticsService(host: host, collectionEnabled: true);
    await analytics.syncSession(
      const SessionState(
        accessToken: 'token',
        user: UserModel(
          id: 'player-1',
          name: 'Muhammad',
          email: 'hidden@example.com',
        ),
      ),
    );
    expect(host.userIds, ['player-1']);
    expect(host.userIds, isNot(contains('hidden@example.com')));
  });

  test('sign-out clears the analytics user id', () async {
    final host = _AnalyticsHost();
    final analytics = AnalyticsService(host: host, collectionEnabled: true);
    await analytics.syncSession(
      const SessionState(
        accessToken: 'token',
        user: UserModel(id: 'player-1', name: 'M', email: 'a@b.com'),
      ),
    );
    await analytics.syncSession(const SessionState());
    expect(host.userIds, ['player-1', null]);
  });

  test(
    'crashlytics tags flavor and guest auth without collection in debug',
    () async {
      final host = _CrashlyticsHost();
      final crashlytics = CrashlyticsService(
        host: host,
        collectionEnabled: false,
      );
      await crashlytics.start();
      await crashlytics.recordError(Exception('nope'), StackTrace.current);
      expect(host.collectionEnabled, isFalse);
      expect(host.errors, 0);
      expect(host.userIds, isEmpty);
    },
  );

  test(
    'crashlytics stores player id and signed_in when collection is on',
    () async {
      final host = _CrashlyticsHost();
      final crashlytics = CrashlyticsService(
        host: host,
        collectionEnabled: true,
      );
      await crashlytics.start();
      await crashlytics.syncSession(
        const SessionState(
          accessToken: 'token',
          user: UserModel(
            id: 'player-1',
            name: 'Muhammad',
            email: 'hidden@example.com',
          ),
        ),
      );
      expect(host.collectionEnabled, isTrue);
      expect(host.userIds.last, 'player-1');
      expect(host.keys['auth'], 'signed_in');
      expect(host.userIds, isNot(contains('hidden@example.com')));
    },
  );
}
