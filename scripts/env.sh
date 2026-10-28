#!/usr/bin/env bash
# Source from any checkout. Explicit environment values always win.
YIXIA_PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
export YIXIA_PROJECT_ROOT
if [[ -z "${FLUTTER_ROOT:-}" && -d /workspace/toolchain/flutter ]]; then
  export FLUTTER_ROOT=/workspace/toolchain/flutter
fi
if [[ -n "${FLUTTER_ROOT:-}" ]]; then export PATH="$FLUTTER_ROOT/bin:$PATH"; fi
if [[ -z "${ANDROID_HOME:-}" ]]; then
  if [[ -n "${ANDROID_SDK_ROOT:-}" ]]; then export ANDROID_HOME="$ANDROID_SDK_ROOT"
  elif [[ -d /workspace/toolchain/android-sdk ]]; then export ANDROID_HOME=/workspace/toolchain/android-sdk
  elif [[ -d "$HOME/Android/Sdk" ]]; then export ANDROID_HOME="$HOME/Android/Sdk"
  elif [[ -d "$HOME/Library/Android/sdk" ]]; then export ANDROID_HOME="$HOME/Library/Android/sdk"
  fi
fi
if [[ -z "${JAVA_HOME:-}" && -d /workspace/toolchain/jdk17 ]]; then
  export JAVA_HOME=/workspace/toolchain/jdk17
fi
if [[ -n "${JAVA_HOME:-}" ]]; then export PATH="$JAVA_HOME/bin:$PATH"; fi
if [[ -n "${ANDROID_HOME:-}" ]]; then
  export ANDROID_SDK_ROOT="$ANDROID_HOME"
  export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
fi
if [[ -d "$YIXIA_PROJECT_ROOT/.tooling/make/usr/bin" ]]; then
  export PATH="$YIXIA_PROJECT_ROOT/.tooling/make/usr/bin:$PATH"
fi
export CI=true
export FLUTTER_SUPPRESS_ANALYTICS=true
