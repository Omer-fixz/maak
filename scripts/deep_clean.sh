#!/usr/bin/env bash
# Deep clean Flutter + Android Gradle outputs (macOS/Linux).
# Run from repo root: bash scripts/deep_clean.sh

set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo ">> flutter clean"
flutter clean

if [[ -f "$ROOT/android/gradlew" ]]; then
  echo ">> ./gradlew clean (android)"
  (cd "$ROOT/android" && ./gradlew clean --no-daemon)
fi

echo ">> Done. Rebuild with: flutter pub get && flutter run"
