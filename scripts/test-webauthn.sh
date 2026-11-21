#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/yixia-webauthn.XXXXXX")
trap 'rm -rf "$work"' EXIT
jdk="${JAVA_HOME:-$HOME/workspace/tools/jdk17}"
"$jdk/bin/javac" -encoding UTF-8 -d "$work" \
  app/android/app/src/main/java/com/yixia/yixia/webauthn/*.java \
  app/android/app/src/test/java/com/yixia/yixia/webauthn/*.java
"$jdk/bin/java" -cp "$work" com.yixia.yixia.webauthn.WebAuthnEngineTest
