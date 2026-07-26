#!/usr/bin/env bash
set -euo pipefail

dart pub global activate flutterfire_cli
flutterfire configure

echo "Now run with:"
echo "flutter run --dart-define=FIREBASE_CONFIGURED=true --dart-define=USE_DEMO_DATA=false"
