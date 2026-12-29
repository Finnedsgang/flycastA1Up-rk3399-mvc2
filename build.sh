#!/bin/bash
# Usage: bash build.sh [work folder]
# Needs git, JDK 21 (JAVA_HOME) and the Android SDK (ANDROID_HOME) with
# platform 36, NDK 28.2.13676358 and CMake 3.22.1.
# Optional: APP_ID=<package name> VERSION_CODE=<number>
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="${1:-$HERE/work}"
BASE=60084ef7da4343be0fa04b789df8afe3e37d1347
: "${ANDROID_HOME:?set ANDROID_HOME to your Android SDK}"
if [ ! -d "$WORK/.git" ]; then
	git clone -c core.autocrlf=false https://github.com/bremen79/flycastA1Up.git "$WORK"
	cd "$WORK"
	git -c advice.detachedHead=false checkout "$BASE"
	git submodule update --init --recursive
	git apply --whitespace=nowarn "$HERE"/patches/*.patch
fi
cd "$WORK/shell/android-studio"
ARGS=()
[ -n "${APP_ID:-}" ] && ARGS+=("-PcabinetAppId=$APP_ID")
[ -n "${VERSION_CODE:-}" ] && ARGS+=("-PcabinetVersionCode=$VERSION_CODE")
sh gradlew assembleRelease --console=plain ${ARGS[@]+"${ARGS[@]}"}
echo "APK: $WORK/shell/android-studio/flycast/build/outputs/apk/release/flycast-release.apk"
