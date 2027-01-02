import 'package:arana360/core/config/app_config.dart';
import 'package:arana360/core/config/google_oauth.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(AppConfig.debugResetRuntimeApplicationId);

  group('GoogleOAuth', () {
    test('keeps Android and iOS client IDs distinct', () {
      expect(GoogleOAuth.androidClientId, contains('q2c7hr5bm655qql40m2kgfq5lkf9bcbh'));
      expect(GoogleOAuth.iosClientId, contains('nhs8s9781o6e9m8151inncnhuqpgs9is'));
      expect(GoogleOAuth.androidClientId, isNot(GoogleOAuth.iosClientId));
    });

    test('reversed iOS URL scheme matches the iOS client ID', () {
      const suffix = '.apps.googleusercontent.com';
      expect(GoogleOAuth.iosClientId, endsWith(suffix));
      final prefix = GoogleOAuth.iosClientId.substring(
        0,
        GoogleOAuth.iosClientId.length - suffix.length,
      );
      expect(
        GoogleOAuth.iosReversedClientId,
        'com.googleusercontent.apps.$prefix',
      );
    });

    test('audience list is the Android and iOS clients', () {
      expect(
        GoogleOAuth.audienceList.split(','),
        [GoogleOAuth.androidClientId, GoogleOAuth.iosClientId],
      );
    });
  });

  group('AppConfig Google Sign-In', () {
    test('is configured from the compiled Android and iOS client IDs', () {
      expect(AppConfig.isGoogleSignInConfigured, isTrue);
      expect(AppConfig.googleAndroidClientId, GoogleOAuth.androidClientId);
      expect(AppConfig.googleIosClientId, GoogleOAuth.iosClientId);
    });

    test('ID-token audience is the Web client Android needs after the picker', () {
      expect(AppConfig.googleServerClientId, GoogleOAuth.webClientId);
      expect(AppConfig.googleIdTokenAudience, GoogleOAuth.webClientId);
    });

    test('Sportivo Dev package uses staging Google clients', () {
      AppConfig.bindRuntimeApplicationId('com.zorixsolutions.arana.dev');
      expect(AppConfig.usesDevelopmentGoogle, isTrue);
      expect(AppConfig.googleServerClientId, GoogleOAuthDevelopment.webClientId);
      expect(AppConfig.googleIosClientId, GoogleOAuthDevelopment.iosClientId);
      expect(
        AppConfig.googleAndroidClientId,
        GoogleOAuthDevelopment.androidClientId,
      );
      expect(
        AppConfig.googleIdTokenAudience,
        GoogleOAuthDevelopment.webClientId,
      );
    });

    test('production package keeps production Google clients', () {
      AppConfig.bindRuntimeApplicationId('com.zorixsolutions.arana');
      expect(AppConfig.usesDevelopmentGoogle, isFalse);
      expect(AppConfig.googleServerClientId, GoogleOAuth.webClientId);
      expect(AppConfig.googleIosClientId, GoogleOAuth.iosClientId);
    });
  });
}
