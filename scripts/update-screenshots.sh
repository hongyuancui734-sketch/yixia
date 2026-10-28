#!/usr/bin/env bash
set -euo pipefail
PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "$PROJECT_ROOT/scripts/env.sh"
mkdir -p "$PROJECT_ROOT/deliver/logs"
cd "$PROJECT_ROOT/app"
flutter test test/screenshots_test.dart --update-goldens --reporter expanded | tee ../deliver/logs/screenshots.log
