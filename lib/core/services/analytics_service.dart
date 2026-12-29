import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:go_router/go_router.dart';

import '../config/app_config.dart';
import '../router/app_router.dart';
import 'firebase_telemetry.dart';
import 'session_state.dart';

/// Firebase Analytics calls. Tests inject a fake so the plugin is never touched.
abstract class AnalyticsHost {
  Future<void> setCollectionEnabled(bool enabled);
  Future<void> setUserId(String? id);
  Future<void> logScreen(String name);
  Future<void> logEvent(String name, [Map<String, Object>? parameters]);
}

class FirebaseAnalyticsHost implements AnalyticsHost {
  FirebaseAnalyticsHost({this.analytics});

  final FirebaseAnalytics? analytics;

  /// Resolved on first use so GetIt can construct this host before
  /// [Firebase.initializeApp].
  FirebaseAnalytics get _client => analytics ?? FirebaseAnalytics.instance;

  @override
  Future<void> setCollectionEnabled(bool enabled) {
    return _client.setAnalyticsCollectionEnabled(enabled);
  }

  @override
  Future<void> setUserId(String? id) {
    return _client.setUserId(id: id);
  }

  @override
  Future<void> logScreen(String name) {
    return _client.logScreenView(screenName: name);
  }

  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) {
    return _client.logEvent(name: name, parameters: parameters);
  }
}

abstract final class AnalyticsEvents {
  static const login = 'login';
  static const venueView = 'venue_view';
  static const courtView = 'court_view';
  static const beginCheckout = 'begin_checkout';
  static const bookingConfirmed = 'booking_confirmed';
}

/// Production screen, identity, and booking events. No email, phone, or name.
class AnalyticsService {
  AnalyticsService({AnalyticsHost? host, bool? collectionEnabled})
    : _host = host ?? FirebaseAnalyticsHost(),
      _collectionEnabled = collectionEnabled ?? firebaseTelemetryEnabled();

  final AnalyticsHost _host;
  final bool _collectionEnabled;

  String? _lastScreen;
  String? _userId;
  void Function()? _detachRouter;
  var _started = false;

  bool get collectionEnabled => _collectionEnabled;

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await _host.setCollectionEnabled(_collectionEnabled);
  }

  void attachRouter(GoRouter router) {
    _detachRouter?.call();
    void publish() {
      recordScreen(router.routeInformationProvider.value.uri.path);
    }

    router.routerDelegate.addListener(publish);
    _detachRouter = () => router.routerDelegate.removeListener(publish);
    publish();
  }

  Future<void> recordScreen(String path) async {
    if (!_collectionEnabled) return;
    final name = path.trim();
    if (name.isEmpty || name == _lastScreen) return;
    _lastScreen = name;
    await _host.logScreen(name);
    if (name == AppRoutes.checkout) {
      await logEvent(AnalyticsEvents.beginCheckout);
    }
  }

  Future<void> syncSession(SessionState session) async {
    if (!_collectionEnabled) return;
    final nextId = session.isAuthenticated ? session.user!.id.trim() : '';
    final previous = _userId ?? '';
    if (nextId == previous) return;
    _userId = nextId.isEmpty ? null : nextId;
    await _host.setUserId(_userId);
  }

  Future<void> logLogin() {
    return logEvent(AnalyticsEvents.login, {'method': 'session'});
  }

  Future<void> logVenueView(String venueId) {
    return logEvent(AnalyticsEvents.venueView, {
      'venue_id': venueId,
      'flavor': AppConfig.flavor,
    });
  }

  Future<void> logCourtView({
    required String venueId,
    required String courtId,
  }) {
    return logEvent(AnalyticsEvents.courtView, {
      'venue_id': venueId,
      'court_id': courtId,
      'flavor': AppConfig.flavor,
    });
  }

  Future<void> logBookingConfirmed({
    required String venueId,
    required String courtId,
  }) {
    return logEvent(AnalyticsEvents.bookingConfirmed, {
      'venue_id': venueId,
      'court_id': courtId,
      'flavor': AppConfig.flavor,
    });
  }

  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {
    if (!_collectionEnabled) return;
    await _host.logEvent(name, parameters);
  }

  void dispose() {
    _detachRouter?.call();
    _detachRouter = null;
  }
}
