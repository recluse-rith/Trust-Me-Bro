# TrustMeBro

**OSINT Investigation Management System**  
Android package: `com.trustmebro.bongbong.app`

TrustMeBro is a school-project Flutter application for organizing ethical, defensive, self-audit, and explicitly authorized open-source intelligence investigations. It collects **possible public matches**, lets the user accept or reject them, assigns confidence, stores notes, and keeps a case history.

> Public search results may be inaccurate. A matching name, username, company, or email does not automatically confirm an identity.

## What is included

The app uses only five main route-level pages:

1. Login
2. Register
3. Dashboard
4. Create Investigation
5. Investigation Detail

Smaller features use tabs, dialogs, dropdowns, and bottom sheets rather than separate pages.

Included source integrations:

- GitHub public user search
- Wikidata entity search
- Wikipedia page search
- OpenAlex author search
- GLEIF legal-entity search
- RDAP domain lookup
- Cloudflare DNS-over-HTTPS for A, AAAA, MX, NS, and TXT records

No credentials are required for the starter demo. Some providers may rate-limit anonymous requests.

## Run the configured Android application

Firebase Android configuration is already included for:

```text
Project ID: trust-me-bro-ff9d1
Project number: 961745644453
Android package: com.trustmebro.bongbong.app
```

Before the first real login:

1. In Firebase Console, enable **Authentication → Sign-in method → Email/Password**.
2. Create a **Cloud Firestore** database.
3. Deploy the included rules:

   ```bash
   firebase login
   firebase deploy --only firestore:rules
   ```

Then run:

```bash
flutter pub get
flutter run
```

The project now uses real Firebase mode by default. For an offline classroom demo, run:

```bash
flutter run --dart-define=USE_DEMO_DATA=true
```

## Flutter version

Use a recent stable Flutter release. If your installation reports old Android boilerplate, regenerate platform files with your current Flutter SDK and preserve the project package name `com.trustmebro.bongbong.app`.

## Firebase Android integration

The project includes:

- `android/app/google-services.json`
- Google Services Gradle plugin `4.5.0`
- Android values in `lib/firebase_options.dart`
- `.firebaserc` configured for `trust-me-bro-ff9d1`

FlutterFire packages already provide the native Firebase SDK dependencies required by `firebase_core`, `firebase_auth`, and `cloud_firestore`. The Android Firebase BoM and native Analytics dependency were not added manually because this Flutter app does not currently use `firebase_analytics` directly.

Do not add a Firebase Admin SDK private key to the Flutter application. Admin credentials belong only on a trusted backend.

## Optional API configuration

GitHub searches work without a token at a lower request limit. OpenAlex may be configured with a key. For local development:

```bash
flutter run \
  --dart-define=GITHUB_TOKEN=YOUR_LOCAL_DEMO_TOKEN \
  --dart-define=OPENALEX_API_KEY=YOUR_KEY
```

For a deployed product, keep secret tokens behind Cloud Functions or another backend instead of embedding them in the mobile application.

## Firestore structure

```text
users/{userId}
investigations/{investigationId}
investigations/{investigationId}/findings/{findingId}
investigations/{investigationId}/history/{historyId}
```

Each investigation contains an `ownerId`. The included `firestore.rules` restricts access to the authenticated owner and makes history records append-only from the client.

## Main workflow

1. Register or log in.
2. Create a person or company investigation.
3. Select relevant public sources.
4. Open the investigation workspace while sources run.
5. Review each finding.
6. Accept, reject, edit, or annotate it.
7. Add manual findings and notes.
8. Review the activity timeline.

## Important limitations

- This MVP does not perform private social-media scraping.
- It does not discover another person’s private Google-connected apps.
- **My Google Connections** only opens the official Google page for the current user’s self-audit.
- Email account-existence scanning is intentionally left as a future backend feature.
- Some public APIs may return no results, ambiguous results, or rate-limit the app.
- Flutter Web may encounter browser CORS restrictions for some providers; Android is the recommended presentation target.
- The project has not been compiled inside the generation environment because the Flutter SDK was unavailable there. Run `flutter analyze` and `flutter test` locally after `flutter pub get`.

## Commands

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter run
```

## Ethical-use statement

TrustMeBro is intended only for education, defensive research, self-auditing, and investigations with explicit authorization. Do not use it for harassment, stalking, credential attacks, identity theft, unauthorized access, or hidden tracking. Respect privacy, platform terms, applicable laws, and the rights of the people represented by public data.
