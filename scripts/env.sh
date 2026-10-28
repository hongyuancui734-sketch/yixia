#!/usr/bin/env bash
# Source this file before Flutter commands; no project path is hard-coded.
export FLUTTER_ROOT=/workspace/toolchain/flutter
export ANDROID_HOME=/workspace/toolchain/android-sdk
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export JAVA_HOME=/workspace/toolchain/jdk17
export PATH="$FLUTTER_ROOT/bin:$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
export CI=true
export FLUTTER_SUPPRESS_ANALYTICS=true
YIXIA_PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
export PATH="$YIXIA_PROJECT_ROOT/.tooling/make/usr/bin:$PATH"
