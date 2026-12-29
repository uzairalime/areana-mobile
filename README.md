# Sportivo (Areana mobile)

Areana player app. Display name is Sportivo. Package ids stay `com.zorixsolutions.arana`.

Run, build, and store commands live in [`command.md`](command.md).

## Firebase flavor files

Source files live under `assets/firebase/`. Native builds read the copied flavor files, not the assets folder.

| Flavor | Android source | iOS source | Android native copy | iOS native copy |
|---|---|---|---|---|
| development | `assets/firebase/development/google-services.json` | `assets/firebase/development/GoogleService-Info.plist` | `android/app/src/development/google-services.json` | `ios/Runner/development/GoogleService-Info.plist` |
| production | `assets/firebase/production/google-services.json` | `assets/firebase/production/GoogleService-Info.plist` | `android/app/src/production/google-services.json` | `ios/Runner/production/GoogleService-Info.plist` |

Download the matching Android `google-services.json` and iOS `GoogleService-Info.plist` from the Firebase console, replace the source files for that flavor, then copy them into the native flavor folders.

Development (`Sportivo Dev`, `com.zorixsolutions.arana.dev`):

```bash
cp assets/firebase/development/google-services.json \
  android/app/src/development/google-services.json
cp assets/firebase/development/GoogleService-Info.plist \
  ios/Runner/development/GoogleService-Info.plist
```

Production (`Sportivo`, `com.zorixsolutions.arana`):

```bash
cp assets/firebase/production/google-services.json \
  android/app/src/production/google-services.json
cp assets/firebase/production/GoogleService-Info.plist \
  ios/Runner/production/GoogleService-Info.plist
```

Both flavors:

```bash
cp assets/firebase/development/google-services.json \
  android/app/src/development/google-services.json
cp assets/firebase/development/GoogleService-Info.plist \
  ios/Runner/development/GoogleService-Info.plist
cp assets/firebase/production/google-services.json \
  android/app/src/production/google-services.json
cp assets/firebase/production/GoogleService-Info.plist \
  ios/Runner/production/GoogleService-Info.plist
```

iOS copies the flavor plist into `ios/Runner/GoogleService-Info.plist` during the Xcode **Firebase Setup** phase. Do not hand-edit that generated file.

A Firebase file change needs a full rebuild, not hot reload or hot restart:

```bash
flutter run --flavor development -t lib/main.dart \
  --dart-define-from-file=config.development.json

flutter run --flavor production -t lib/main.dart \
  --dart-define-from-file=config.production.json
```

Regenerate native flavors only when an app id or display name also changes:

```bash
dart run flutter_flavorizr -f
cd ios && pod install && cd ..
```
