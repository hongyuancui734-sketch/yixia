#!/usr/bin/env bash
set -euo pipefail
cd /workspace/yixia-codex
source scripts/env.sh
mkdir -p deliver/logs
cd app
flutter --version > ../deliver/logs/flutter-version.log
flutter pub get > ../deliver/logs/pub-get.log
dart format --output=none --set-exit-if-changed lib test integration_test | tee ../deliver/logs/format.log
flutter analyze | tee ../deliver/logs/analyze-final.log
# Golden baselines are reviewed and committed, never updated in verification.
flutter test --reporter expanded | tee ../deliver/logs/test-final.log
flutter build apk --release --split-per-abi | tee ../deliver/logs/build-release.log
cd ..
for abi in arm64-v8a armeabi-v7a x86_64; do
  cp "app/build/app/outputs/flutter-apk/app-$abi-release.apk" "deliver/yixia-1.0.0-$abi.apk"
  "$ANDROID_HOME/build-tools/36.0.0/apksigner" verify --verbose --print-certs "deliver/yixia-1.0.0-$abi.apk" > "deliver/logs/signature-$abi.log"
done
cp deliver/logs/signature-arm64-v8a.log deliver/logs/release-signature.log
"$ANDROID_HOME/build-tools/36.0.0/aapt" dump badging deliver/yixia-1.0.0-arm64-v8a.apk > deliver/logs/release-metadata.log
sha256sum deliver/yixia-1.0.0-*.apk > deliver/SHA256SUMS
python3 scripts/check-secrets.py | tee deliver/logs/secret-scan.log
printf '%s\n' 'Verification completed. Live mail, biometric hardware and user WebDAV checks are listed in docs/TODO_宏源.md.'
