import 'package:flutter/foundation.dart';

import 'google_oauth.dart';

/// Runtime config from `--dart-define-from-file=config.*.json`.
class AppConfig {
  AppConfig._();

  static const String flavor = String.fromEnvironment(
    'FLAVOR',
    defaultValue: 'production',
  );

  /// Live API. An Xcode archive that omits `--dart-define-from-file`
  /// still has to reach the public host, not a developer machine.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.arenax.buzz/api/',
  );

  /// Native applicationId / bundle id. Production is
  /// `com.zorixsolutions.arana`; development uses the `.dev` suffix.
  static const String applicationId = String.fromEnvironment(
    'APPLICATION_ID',
    defaultValue: 'com.zorixsolutions.arana',
  );

  /// When true, repositories serve delayed mock data instead of Dio.
  /// Flip to false in config when the real API is ready.
  static const bool useMockApi = bool.fromEnvironment(
    'USE_MOCK_API',
    defaultValue: false,
  );

  /// Web client ID. Android needs this to mint an ID token after the
  /// account picker. Production defaults stay on the arena Web client.
  static const String _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: GoogleOAuth.webClientId,
  );

  static const String _googleAndroidClientId = String.fromEnvironment(
    'GOOGLE_ANDROID_CLIENT_ID',
    defaultValue: GoogleOAuth.androidClientId,
  );

  static const String _googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: GoogleOAuth.iosClientId,
  );

  static String? _runtimeApplicationId;

  /// Records the installed package / bundle id so a `.dev` build keeps
  /// staging Google clients even when dart-defines were omitted.
  static void bindRuntimeApplicationId(String? applicationId) {
    final value = applicationId?.trim() ?? '';
    _runtimeApplicationId = value.isEmpty ? null : value;
  }

  @visibleForTesting
  static void debugResetRuntimeApplicationId() {
    _runtimeApplicationId = null;
  }

  static String get resolvedApplicationId =>
      _runtimeApplicationId ?? applicationId;

  /// Sportivo Dev (`*.dev`) always talks to the staging Google project.
  static bool get usesDevelopmentGoogle =>
      resolvedApplicationId.endsWith('.dev') || flavor == 'development';

  static String get googleServerClientId => usesDevelopmentGoogle
      ? GoogleOAuthDevelopment.webClientId
      : _googleServerClientId;

  static String get googleAndroidClientId => usesDevelopmentGoogle
      ? GoogleOAuthDevelopment.androidClientId
      : _googleAndroidClientId;

  static String get googleIosClientId => usesDevelopmentGoogle
      ? GoogleOAuthDevelopment.iosClientId
      : _googleIosClientId;

  static bool get isGoogleSignInConfigured =>
      googleAndroidClientId.trim().isNotEmpty ||
      googleIosClientId.trim().isNotEmpty ||
      googleServerClientId.trim().isNotEmpty;

  /// Audience passed to `GoogleSignIn.initialize(serverClientId:)`.
  /// Android Credential Manager requires the Web client ID here.
  static String get googleIdTokenAudience {
    final web = googleServerClientId.trim();
    if (web.isNotEmpty) return web;
    return usesDevelopmentGoogle
        ? GoogleOAuthDevelopment.webClientId
        : GoogleOAuth.webClientId;
  }

  static bool get isDevelopment => flavor == 'development';

  static bool get isProduction => flavor == 'production';

  /// Sportivo Dev and the `.dev` package share the staging website.
  static bool get usesStagingSite =>
      resolvedApplicationId.endsWith('.dev') || flavor == 'development';

  static const String productionWebOrigin = 'https://sportivo.pk';
  static const String stagingWebOrigin = 'https://stagging.sportivo.pk';

  /// Public site for shared venue, join, and legal links.
  static String publicWebOriginFor({String? flavor, String? applicationId}) {
    final id = (applicationId ?? resolvedApplicationId).trim();
    final resolvedFlavor = flavor ?? AppConfig.flavor;
    if (id.endsWith('.dev') || resolvedFlavor == 'development') {
      return stagingWebOrigin;
    }
    return productionWebOrigin;
  }

  static String get publicWebOrigin => publicWebOriginFor();

  /// Microsoft Clarity project used for session replay / heatmaps.
  static const String clarityProjectId = String.fromEnvironment(
    'CLARITY_PROJECT_ID',
    defaultValue: 'zj4sw76dfz',
  );

  /// Production release builds send Clarity. Development and debug stay silent.
  static bool clarityCollectionEnabled({
    String? flavor,
    bool debug = kDebugMode,
    String? projectId,
  }) {
    return (flavor ?? AppConfig.flavor) == 'production' &&
        !debug &&
        (projectId ?? clarityProjectId).trim().isNotEmpty;
  }

  static bool get isClarityEnabled => clarityCollectionEnabled();
}
