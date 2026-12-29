# Sportivo (Areana mobile)

Areana player app. Display name is Sportivo. Package ids stay `com.zorixsolutions.arana`.

Run, build, and store commands live in [`command.md`](command.md).

## Firebase flavor files

Download the matching Android `google-services.json` and iOS `GoogleService-Info.plist` from the Firebase console and replace the source files:

| Flavor | Android | iOS |
|---|---|---|
| development | `assets/firebase/development/google-services.json` | `assets/firebase/development/GoogleService-Info.plist` |
| production | `assets/firebase/production/google-services.json` | `assets/firebase/production/GoogleService-Info.plist` |

Then copy those files into the native flavor folders with Flavorizr:

```bash
dart run flutter_flavorizr -p google:firebase -f
```

That writes:

- `android/app/src/development/google-services.json`
- `android/app/src/production/google-services.json`
- `ios/Runner/development/GoogleService-Info.plist`
- `ios/Runner/production/GoogleService-Info.plist`

iOS copies the flavor plist into `ios/Runner/GoogleService-Info.plist` during the Xcode **Firebase Setup** phase. Do not hand-edit that generated file.

A Firebase file change needs a full rebuild, not hot reload or hot restart:

```bash
flutter run --flavor development -t lib/main.dart \
  --dart-define-from-file=config.development.json

flutter run --flavor production -t lib/main.dart \
  --dart-define-from-file=config.production.json
```

## Google Sign-In flavor IDs

Development uses Firebase/Google Cloud project `sportivo-dev`. Production stays on `arena-b60be`. After changing OAuth clients, update:

- `config.development.json` or `config.production.json`
- iOS: `ios/Flutter/GoogleSignIn.development.xcconfig` or `ios/Flutter/GoogleSignIn.xcconfig`

Then do a full rebuild with the matching `--flavor` and `--dart-define-from-file`.

Regenerate native flavors when an app id or display name also changes:

```bash
dart run flutter_flavorizr -f
cd ios && pod install && cd ..
```
