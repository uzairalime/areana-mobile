/// Google OAuth clients for the player app.
///
/// Android Sign-In matches package `com.zorixsolutions.arana` + SHA-1.
/// iOS Sign-In uses [iosClientId] and the reversed URL scheme in Info.plist.
/// The API accepts both IDs as ID-token `aud` values (`GOOGLE_CLIENT_IDS`).
abstract final class GoogleOAuth {
  static const androidClientId =
      '404837736422-q2c7hr5bm655qql40m2kgfq5lkf9bcbh.apps.googleusercontent.com';

  /// Web client. Android Credential Manager needs this as `serverClientId`
  /// to mint an ID token after the account picker.
  static const webClientId =
      '404837736422-fn2ut8ij3qua73c1d7o82uqs0qetl2ek.apps.googleusercontent.com';

  static const iosClientId =
      '404837736422-nhs8s9781o6e9m8151inncnhuqpgs9is.apps.googleusercontent.com';

  static const iosReversedClientId =
      'com.googleusercontent.apps.404837736422-nhs8s9781o6e9m8151inncnhuqpgs9is';

  static const audienceList = '$androidClientId,$iosClientId';
}

/// Staging / Sportivo Dev clients in Firebase project `sportivo-dev`.
/// Used when the installed package is `com.zorixsolutions.arana.dev`, even if
/// an Xcode archive omitted `--dart-define-from-file`.
abstract final class GoogleOAuthDevelopment {
  static const androidClientId =
      '500364869438-rr9789jo86ok7neu1tcumgtf2eh5arat.apps.googleusercontent.com';

  static const webClientId =
      '500364869438-vrta6rbuhnmd92oqel67gd2s1edprh8r.apps.googleusercontent.com';

  static const iosClientId =
      '500364869438-phhsbejh8pfduraekjbdkgs0vpsfl26i.apps.googleusercontent.com';

  static const iosReversedClientId =
      'com.googleusercontent.apps.500364869438-phhsbejh8pfduraekjbdkgs0vpsfl26i';
}
