#!/usr/bin/env bash
set -euo pipefail
YIXIA_PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$YIXIA_PROJECT_ROOT"
source scripts/env.sh
python3 scripts/check-localization.py
bash scripts/test-webauthn.sh
for tool in flutter java keytool python3 make cc; do
  command -v "$tool" >/dev/null || { printf 'Missing build tool: %s. Follow README environment setup.\n' "$tool" >&2; exit 1; }
done
if [[ -z "${ANDROID_HOME:-}" || ! -x "$ANDROID_HOME/build-tools/36.0.0/apksigner" ]]; then
  printf '%s\n' 'Install Android build-tools 36.0.0 and set ANDROID_HOME; see README.' >&2
  exit 1
fi
if [[ ! -f .local/signing/release.properties || ! -f .local/signing/yixia-release.jks ]]; then
  printf '%s\n' 'Restore the existing release identity with scripts/restore-signing.sh before a full release verification.' >&2
  exit 1
fi
mkdir -p deliver/logs
YIXIA_VERSION=$(python3 -c "from pathlib import Path; print(next(s for s in Path('app/pubspec.yaml').read_text().splitlines() if s.startswith('version:')).split()[1].split('+')[0])")
python3 -m unittest discover -s scripts/tests -v 2>&1 | tee deliver/logs/signing-restore-tests.log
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
  cp "app/build/app/outputs/flutter-apk/app-$abi-release.apk" "deliver/yixia-$YIXIA_VERSION-$abi.apk"
  "$ANDROID_HOME/build-tools/36.0.0/apksigner" verify --verbose --print-certs "deliver/yixia-$YIXIA_VERSION-$abi.apk" > "deliver/logs/signature-$abi.log"
done
cp deliver/logs/signature-arm64-v8a.log deliver/logs/release-signature.log
"$ANDROID_HOME/build-tools/36.0.0/aapt" dump badging "deliver/yixia-$YIXIA_VERSION-arm64-v8a.apk" > deliver/logs/release-metadata.log
sha256sum "deliver/yixia-$YIXIA_VERSION-"*.apk > deliver/SHA256SUMS
python3 scripts/check-release.py | tee deliver/logs/release-upgrade-check.log
python3 scripts/check-secrets.py | tee deliver/logs/secret-scan.log
printf '%s\n' 'Verification completed. Live mail, biometric hardware and user WebDAV checks are listed in docs/TODO_宏源.md.'
