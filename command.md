# Commands — Areana mobile

Run from the project root. The app is the Areana player app (same API
and flows as user-web). The display name is Sportivo. Package ids stay
`com.zorixsolutions.arana`.

## Environment matrix

| | Development | Production |
|---|-------------|------------|
| Flavor | `development` | `production` |
| Config file | `config.development.json` | `config.production.json` |
| Android applicationId | `com.zorixsolutions.arana.dev` | `com.zorixsolutions.arana` |
| iOS bundleId | `com.zorixsolutions.arana.dev` | `com.zorixsolutions.arana` |
| App name | Sportivo Dev | Sportivo |
| Public website | `https://stagging.sportivo.pk` | `https://sportivo.pk` |
| API | `http://<Mac LAN IP>:3000/api/` | placeholder, mock on — not for live testing |
| Mock | off | on |
| Cursor / VS Code | **[Dev] Debug** / Profile / Release | **[Prod] Debug** / Profile / Release |
| Xcode scheme | `development` | `production` |

Development points at the local Areana API on the Mac (`:3000`, with the
`/api/` prefix). `localhost` on a phone means the phone itself, so the
dev base URL must be the Mac's LAN IP (find it with
`ipconfig getifaddr en0` on the Mac; it changes with the network).
The phone and the Mac must be on the same Wi-Fi, and the backend must
be running (`npm run start:dev` in `areana-api`).

Config is compiled in via `--dart-define-from-file` — editing a config
file requires a **full rebuild**. Hot reload does not pick it up.

---

## One-time setup

```bash
flutter pub get
```

If iOS schemes are missing:

```bash
dart run flutter_flavorizr -f
cd ios && pod install && cd ..
```

Both flavors share `AppIcon`. Do not add `AppIcon-development`.

---

## Dev run

```bash
./script.sh run development
```

or the long form:

```bash
flutter run --flavor development -t lib/main.dart \
  --dart-define-from-file=config.development.json
```

## Verify after a pull (no Flutter on the agent VM, so this is a Mac step)

```bash
git pull
flutter pub get
flutter analyze
```

Then a full rebuild — not hot restart — before testing, especially
after a config change.

Booking is three steps: `/booking/slot` (court, date, consecutive times),
`/booking/details` (name and mobile), then `/booking/checkout`
(review and confirm). Each step uses the same compact header with
back, title, and progress. Details keeps the slot recap and contact
fields in one sheet that fills the step. A new booking can take up
to 24 consecutive slots. Guests log in with `?next=details`.
Reschedule skips the details step. The date strip and Custom calendar include
today through the venue `maxAdvanceDays` day, so a 14-day venue still
opens the date 14 days ahead. Arena detail shows Location, then
Recommended venues, then Refund policy, then Questions & answers
from `GET venues/:id` `faqs` when the venue has any.

## Production run

```bash
flutter run --flavor production -t lib/main.dart \
  --dart-define-from-file=config.production.json
```

**Cursor / VS Code:** Run and Debug → **[Dev] Debug** or **[Prod] Debug**.

---

## Android — APK

```bash
flutter build apk --flavor development --release -t lib/main.dart \
  --dart-define-from-file=config.development.json

flutter build apk --flavor production --release -t lib/main.dart \
  --dart-define-from-file=config.production.json
```

Outputs:

- `build/app/outputs/flutter-apk/app-development-release.apk`
- `build/app/outputs/flutter-apk/app-production-release.apk`

---

## Android — Play Store (AAB)

Release builds are signed with the upload keystore in `android/app/upload-keystore.jks` (`android/key.properties`). Both files are gitignored. Back them up: Play ties later updates to this upload key. A release build fails if `android/key.properties` is missing, so a debug-signed bundle cannot be uploaded by accident.

The app has two native flavors. Staging / Play testing uses **development** (`Sportivo Dev`, `com.zorixsolutions.arana.dev`). The live store listing uses **production** (`Sportivo`, `com.zorixsolutions.arana`).

Staging:

```bash
flutter build appbundle --flavor development --release -t lib/main.dart \
  --dart-define-from-file=config.development.json
```

Production:

```bash
flutter build appbundle --flavor production --release -t lib/main.dart \
  --dart-define-from-file=config.production.json
```

Outputs:

- `build/app/outputs/bundle/developmentRelease/app-development-release.aab`
- `build/app/outputs/bundle/productionRelease/app-production-release.aab`

---

## iOS

```bash
flutter build ios --flavor development --release -t lib/main.dart \
  --dart-define-from-file=config.development.json

flutter build ipa --flavor production --release -t lib/main.dart \
  --dart-define-from-file=config.production.json
```

Open `ios/Runner.xcworkspace`, pick scheme **development** or **production**, then Run / Archive.

After flavors, always pass `--flavor`. Staging Play uploads use **development**. Live Play uploads use **production**.

Shared venue links follow the flavor website. Sportivo Dev shares
`https://stagging.sportivo.pk/venues/<slug>`. Production shares
`https://sportivo.pk/venues/<slug>`.

## Microsoft Clarity

Production release builds send Clarity session replay. Development/staging and debug builds keep Clarity off. Identity is the player id only — never email, phone, or name. `CLARITY_PROJECT_ID` lives in `config.production.json`. A config change needs a full rebuild.

## Firebase Analytics and Crashlytics

Production release builds send Google Analytics and Crashlytics. Development/staging and debug builds keep collection off. Identity is the player id only — never email, phone, or name.

Enable Google Analytics and Crashlytics in the Firebase console for project `arena-b60be` (account `zorixsolution@gmail.com`). If the console regenerates app config, replace the source files under `assets/firebase/<flavor>/`, then run:

```bash
dart run flutter_flavorizr -p google:firebase -f
```

The production iOS plist must show Analytics enabled. iOS copies `ios/Runner/<flavor>/GoogleService-Info.plist` into `ios/Runner/GoogleService-Info.plist` during the Xcode Firebase Setup phase. After a Firebase file change, do a full rebuild.

A native plugin change needs a full rebuild, not hot restart. iOS archives upload dSYMs through the Crashlytics run script. If a build uses `--split-debug-info`, upload Android symbols with:

```bash
firebase crashlytics:symbols:upload --app=FIREBASE_APP_ID PATH/TO/symbols
```

---

## Config keys

| Key | Purpose |
|-----|---------|
| `FLAVOR` | `development` or `production` |
| `API_BASE_URL` | Backend API base, with the `/api/` prefix and a trailing `/` |
| `USE_MOCK_API` | `true` = delayed mock data instead of Dio (auth only, after the migration); `false` = live API |
| `CLARITY_PROJECT_ID` | Microsoft Clarity project. Used only by production release builds |
| `GOOGLE_SERVER_CLIENT_ID` | Web OAuth client. Android uses this as the ID-token audience |
| `GOOGLE_ANDROID_CLIENT_ID` | Android OAuth client for that flavor's package + SHA-1 |
| `GOOGLE_IOS_CLIENT_ID` | iOS OAuth client for that flavor's bundle id |

Development Google IDs come from Firebase/Google Cloud project `sportivo-dev`. Production IDs stay on `arena-b60be`. iOS also reads the matching client from `ios/Flutter/GoogleSignIn.development.xcconfig` or `ios/Flutter/GoogleSignIn.xcconfig`.

Edit `config.development.json` and `config.production.json`, then
rebuild fully.

See `docs/API.md` for the full Areana endpoint contract.
