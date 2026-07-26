# Firebase configuration status

## Integrated into this project

- Firebase project ID: `trust-me-bro-ff9d1`
- Firebase project number: `961745644453`
- Android package: `com.trustmebro.bongbong.app`
- Android Firebase app ID configured
- `android/app/google-services.json` installed
- Google Services Gradle plugin `4.5.0` registered and applied
- `lib/firebase_options.dart` configured for Android
- Real Firebase mode enabled by default
- `.firebaserc` points Firebase CLI to `trust-me-bro-ff9d1`

## Still required in Firebase Console

1. Enable **Authentication > Sign-in method > Email/Password**.
2. Create a **Cloud Firestore** database.
3. Deploy the included Firestore rules:

   ```bash
   firebase login
   firebase deploy --only firestore:rules
   ```

## Optional API credentials

- `GITHUB_TOKEN`: optional; improves GitHub request limits.
- `OPENALEX_API_KEY`: optional; enables authenticated OpenAlex requests.

Run the real Android app normally:

```bash
flutter pub get
flutter run
```

Run offline demo mode when needed:

```bash
flutter run --dart-define=USE_DEMO_DATA=true
```
