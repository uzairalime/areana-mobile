import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../support/firebase_flavor_files.dart';

void main() {
  test('iOS Firebase Setup script switches plist by flavor', () {
    final script = File('ios/firebaseScript.sh').readAsStringSync();
    expect(script, contains('*-development'));
    expect(script, contains('*-production'));
    expect(script, contains('Runner/development/GoogleService-Info.plist'));
    expect(script, contains('Runner/production/GoogleService-Info.plist'));
  });

  test('flavorizr.yaml points at per-flavor Firebase configs', () {
    final yaml = File('flavorizr.yaml').readAsStringSync();
    expect(yaml, contains('google:firebase'));
    for (final flavor in FirebaseFlavorFiles.flavors) {
      expect(
        yaml,
        contains('assets/firebase/$flavor/google-services.json'),
      );
      expect(
        yaml,
        contains('assets/firebase/$flavor/GoogleService-Info.plist'),
      );
    }
  });

  test('development and production use separate Firebase projects', () {
    final development = FirebaseFlavorFiles('development');
    final production = FirebaseFlavorFiles('production');
    expect(
      development.androidSource.readAsStringSync(),
      isNot(production.androidSource.readAsStringSync()),
    );
    expect(
      development.iosSource.readAsStringSync(),
      isNot(production.iosSource.readAsStringSync()),
    );
    expect(development.plistValue('PROJECT_ID'), 'sportivo-dev');
    expect(production.plistValue('PROJECT_ID'), 'arena-b60be');
  });

  for (final flavor in FirebaseFlavorFiles.flavors) {
    final files = FirebaseFlavorFiles(flavor);

    test('$flavor Android JSON matches that flavor package', () {
      expect(files.androidSource.existsSync(), isTrue);
      expect(
        files.androidPackageNames,
        contains(files.expectedApplicationId),
      );
    });

    test('$flavor iOS plist matches that flavor bundle', () {
      expect(files.iosSource.existsSync(), isTrue);
      expect(files.plistValue('PROJECT_ID'), files.expectedProjectId);
      expect(files.plistValue('GCM_SENDER_ID'), files.expectedSenderId);
      expect(files.plistValue('BUNDLE_ID'), files.expectedApplicationId);
      expect(files.plistValue('GOOGLE_APP_ID'), contains(':ios:'));
    });

    test('$flavor native copies exist for Android and iOS', () {
      expect(files.androidNative.existsSync(), isTrue);
      expect(files.iosNative.existsSync(), isTrue);
      expect(
        files.androidNative.readAsStringSync(),
        files.androidSource.readAsStringSync(),
      );
      expect(
        files.iosNative.readAsStringSync(),
        files.iosSource.readAsStringSync(),
      );
    });
  }
}
