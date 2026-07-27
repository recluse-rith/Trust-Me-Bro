# TrustMeBro — OSINT Investigation Management System

An ethical OSINT (Open-Source Intelligence) investigation tool built with Flutter. Search 11+ public data sources simultaneously, auto-validate findings across sources, and export professional PDF reports.

## Features

- **Multi-Source OSINT Search** — Query 11 public APIs in parallel (Wikipedia, Wikidata, GitHub, DuckDuckGo, OpenAlex, Crossref, ORCID, EmailRep, XposedOrNot, Google Knowledge Graph, Social Profiles)
- **Cross-Source Auto-Confirmation** — Automatically verifies findings when multiple sources agree (2+ sources = confirmed, 3+ = strong consensus)
- **PDF Report Export** — Generate and share investigation reports via Telegram, email, or save to device
- **Real-Time Search Progress** — Live status tracking for each API source
- **Firebase Backend** — Cloud sync across devices with email/password auth
- **Custom Fields** — Add manual notes and custom data to any investigation

## Tech Stack

| Technology | Purpose |
|------------|---------|
| Flutter + Dart | Cross-platform UI framework |
| Firebase Auth | User authentication |
| Cloud Firestore | Cloud database |
| Provider | State management |
| http | API requests |
| pdf | PDF generation |
| share_plus | File sharing |
| permission_handler | Storage permissions |

## OSINT Sources

| Source | Data Type |
|--------|-----------|
| Wikipedia | Article excerpts |
| Wikidata | Structured entity data |
| GitHub | Developer profiles |
| DuckDuckGo | Reference summaries |
| OpenAlex | Academic authors |
| Crossref | Publications |
| ORCID | Researcher profiles |
| EmailRep | Email reputation |
| XposedOrNot | Data breach checks |
| Google KG | Entity descriptions |
| Social Profiles | Profile URL generation |

---

## How to Run

### Prerequisites

- **Flutter SDK** 3.3+ — [Install Flutter](https://docs.flutter.dev/get-started/install)
- **Firebase project** — Create at https://console.firebase.google.com
- **Git** — To clone the repository

### Step 1: Clone the Repository

```bash
git clone https://github.com/recluse-rith/Trust-Me-Bro.git
cd Trust-Me-Bro
```

### Step 2: Install Dependencies

```bash
flutter pub get
```

### Step 3: Firebase Setup

1. Go to https://console.firebase.google.com
2. Create a new project (or use existing)
3. Enable **Email/Password** authentication:
   - Go to **Authentication** → **Sign-in method** → Enable **Email/Password**
4. Create a **Cloud Firestore** database:
   - Go to **Cloud Firestore** → **Create database** → Start in **test mode**
5. Register your Android app:
   - Go to **Project settings** → **Your apps** → Add Android package `com.trustmebro.bongbong.app`
   - Download `google-services.json`
   - Place it in `android/app/google-services.json`
6. Generate Firebase options:
   ```bash
   flutterfire configure --project=trust-me-bro-ff9d1
   ```

### Step 4: Run the App

**For Android:**
```bash
flutter run
```

**For Web:**
```bash
flutter run -d chrome
```

**For iOS (Mac only):**
```bash
flutter run -d ios
```

### Step 5: Build Release APK

```bash
flutter build apk --release
```

Output: `build/app/outputs/flutter-apk/app-release.apk`

---

## Data Flow

```
User → Flutter App → OSINT APIs → Findings → Firestore
                    ↓
              Deduplicate → Cross-reference → Score → Display
```

## Storage Structure

```
Firestore
└── investigations (collection)
    └── {id} (document)
        ├── title, targetName, username, email, status
        ├── selectedSources[], customProfile{}
        └── findings (subcollection)
            └── {id} (document)
                ├── category, label, value
                ├── sourceName, sourceUrl
                ├── confidence, reviewStatus, note
                └── collectedAt
```

## CRUD Operations

| Operation | Investigations | Findings |
|-----------|---------------|----------|
| Create | ✅ | ✅ |
| Read | ✅ | ✅ |
| Update | ✅ | ✅ |
| Delete | ✅ | ✅ (cascade) |

## Project Structure

```
lib/
├── main.dart                    # App entry point
├── firebase_options.dart        # Firebase configuration
├── data/
│   ├── app_config.dart          # App constants
│   └── repositories/
│       ├── auth_service.dart    # Firebase auth logic
│       ├── auth_provider.dart   # Auth state management
│       ├── firestore_service.dart # Database operations
│       ├── investigation_provider.dart # Investigation state
│       ├── osint_search_service.dart   # Search orchestrator
│       └── [11 source services]  # Individual API services
├── models/
│   ├── investigation.dart
│   ├── finding.dart
│   ├── user_profile.dart
│   ├── source_progress.dart
│   └── enums.dart
└── ui/
    ├── screens/
    │   ├── splash_screen.dart
    │   ├── login_screen.dart
    │   ├── register_screen.dart
    │   ├── dashboard_screen.dart
    │   ├── create_investigation_screen.dart
    │   └── investigation_detail_screen.dart
    └── widgets/
        ├── hacker_eye_loader.dart
        ├── skeleton_loaders.dart
        ├── profile_summary.dart
        ├── finding_card.dart
        └── ...
```

## Contributors

- **Rith Soanrithronn** — OSINT services, cross-referencing, profile summary, PDF export
- **Dachafy** — Auth, screens, investigation management, UI components

## License

School project — for educational purposes only.
