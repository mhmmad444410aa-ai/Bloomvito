#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
godot --version | grep -F '4.7.2.stable.official.ed1daf0bf'
godot --headless --editor --quit
report=$(mktemp)
timeout 30 godot --headless --script verify.gd | tee "$report"
test "$(grep -cE '^[0-9]+ \|' "$report")" = 48
apk="${1:-$PWD/../Bloomvito-0.5.0-debug.apk}"
godot --headless --export-debug Android "$apk"
tools="${ANDROID_HOME:?Set ANDROID_HOME}/build-tools/35.0.0"
"$tools/apksigner" verify --verbose "$apk"
"$tools/zipalign" -c -P 16 4 "$apk"
"$tools/aapt" dump badging "$apk" | grep -E '^package:|^sdkVersion|^targetSdkVersion|^native-code:|^uses-permission'
for abi in arm64-v8a x86_64; do
    unzip -l "$apk" "lib/$abi/libgodot_android.so" | grep libgodot_android.so
done
sha256sum "$apk"
