#!/usr/bin/env bash
set -euo pipefail
PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "$PROJECT_ROOT/scripts/env.sh"
mkdir -p "$PROJECT_ROOT/deliver/logs"
cd "$PROJECT_ROOT/app"
flutter --version | tee ../deliver/logs/flutter-version.log
flutter pub get | tee ../deliver/logs/pub-get.log
dart format --output=none --set-exit-if-changed lib test | tee ../deliver/logs/format.log
flutter analyze | tee ../deliver/logs/analyze.log
# Compare reviewed golden baselines. Never update them during verification.
flutter test --reporter expanded | tee ../deliver/logs/test.log
flutter build apk --debug | tee ../deliver/logs/build-apk.log
cp build/app/outputs/flutter-apk/app-debug.apk ../deliver/yixia-debug.apk
"$ANDROID_HOME/build-tools/36.0.0/apksigner" verify --verbose ../deliver/yixia-debug.apk | tee ../deliver/logs/apk-signature.log
"$ANDROID_HOME/build-tools/36.0.0/aapt" dump badging ../deliver/yixia-debug.apk > ../deliver/logs/apk-metadata.log
flutter build apk --split-per-abi | tee ../deliver/logs/build-split-apk.log
cp build/app/outputs/flutter-apk/app-arm64-v8a-release.apk ../deliver/yixia-arm64-v8a.apk
"$ANDROID_HOME/build-tools/36.0.0/apksigner" verify --verbose ../deliver/yixia-arm64-v8a.apk | tee ../deliver/logs/arm64-signature.log
"$ANDROID_HOME/build-tools/36.0.0/aapt" dump badging ../deliver/yixia-arm64-v8a.apk > ../deliver/logs/arm64-metadata.log
cd "$PROJECT_ROOT"
sha256sum deliver/yixia-debug.apk > deliver/yixia-debug.apk.sha256
sha256sum deliver/yixia-arm64-v8a.apk > deliver/yixia-arm64-v8a.apk.sha256
