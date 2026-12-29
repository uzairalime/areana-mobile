import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('development Google IDs are the sportivo-dev clients', () {
    final config = jsonDecode(
      File('config.development.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(
      config['GOOGLE_SERVER_CLIENT_ID'],
      '500364869438-vrta6rbuhnmd92oqel67gd2s1edprh8r.apps.googleusercontent.com',
    );
    expect(
      config['GOOGLE_ANDROID_CLIENT_ID'],
      '500364869438-rr9789jo86ok7neu1tcumgtf2eh5arat.apps.googleusercontent.com',
    );
    expect(
      config['GOOGLE_IOS_CLIENT_ID'],
      '500364869438-phhsbejh8pfduraekjbdkgs0vpsfl26i.apps.googleusercontent.com',
    );
  });

  test('production Google IDs stay on the arena clients', () {
    final config = jsonDecode(
      File('config.production.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(
      config['GOOGLE_SERVER_CLIENT_ID'],
      '404837736422-fn2ut8ij3qua73c1d7o82uqs0qetl2ek.apps.googleusercontent.com',
    );
    expect(
      config['GOOGLE_ANDROID_CLIENT_ID'],
      '404837736422-q2c7hr5bm655qql40m2kgfq5lkf9bcbh.apps.googleusercontent.com',
    );
    expect(
      config['GOOGLE_IOS_CLIENT_ID'],
      '404837736422-nhs8s9781o6e9m8151inncnhuqpgs9is.apps.googleusercontent.com',
    );
  });

  test(
    'iOS development Sign-In uses the sportivo-dev client and URL scheme',
    () {
      final development = File('ios/Flutter/GoogleSignIn.development.xcconfig')
          .readAsStringSync();
      expect(
        development,
        contains(
          'GOOGLE_IOS_CLIENT_ID=500364869438-phhsbejh8pfduraekjbdkgs0vpsfl26i.apps.googleusercontent.com',
        ),
      );
      expect(
        development,
        contains(
          'GOOGLE_IOS_REVERSED_CLIENT_ID=com.googleusercontent.apps.500364869438-phhsbejh8pfduraekjbdkgs0vpsfl26i',
        ),
      );
      for (final name in [
        'developmentDebug.xcconfig',
        'developmentProfile.xcconfig',
        'developmentRelease.xcconfig',
      ]) {
        expect(
          File('ios/Flutter/$name').readAsStringSync(),
          contains('GoogleSignIn.development.xcconfig'),
        );
      }
    },
  );

  test('iOS production Sign-In keeps the arena client', () {
    final production = File('ios/Flutter/GoogleSignIn.xcconfig')
        .readAsStringSync();
    expect(
      production,
      contains(
        'GOOGLE_IOS_CLIENT_ID=404837736422-nhs8s9781o6e9m8151inncnhuqpgs9is.apps.googleusercontent.com',
      ),
    );
    for (final name in [
      'productionDebug.xcconfig',
      'productionProfile.xcconfig',
      'productionRelease.xcconfig',
    ]) {
      expect(
        File('ios/Flutter/$name').readAsStringSync(),
        contains('#include "GoogleSignIn.xcconfig"'),
      );
    }
  });
}
