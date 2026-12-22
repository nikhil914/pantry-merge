#!/usr/bin/env bash
# Builds the Play Store bundle at build/pantry_merge.aab from the "Play" export preset.
# Needs Godot 4.6.3 with Android export templates, JDK 17 or newer (JAVA_HOME) and an
# Android SDK (ANDROID_HOME) with platform 36 and build-tools 36.1.0. The first run
# downloads Gradle and its dependencies.
# Signs with the upload key when these are set, otherwise leaves the bundle unsigned:
#   GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD
#   RELEASE_KEY_PASSWORD, only when the key password differs from the keystore password
# Usage: tools/build_aab.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
OUT=build/pantry_merge.aab

if [ "$(grep -c '^version/code=' export_presets.cfg)" != 2 ] || [ "$(grep '^version/code=' export_presets.cfg | sort -u | wc -l)" != 1 ]; then
  echo "version/code must be the same in both presets of export_presets.cfg" >&2
  exit 1
fi

mkdir -p build
rm -f "$OUT"
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
"$GODOT" --headless --path . --install-android-build-template --export-release Play "$OUT"
test -s "$OUT"

if [ -z "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:-}" ]; then
  echo "Built $OUT (unsigned: Play needs it signed with the upload key)"
  exit 0
fi
: "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?set the key alias}"
: "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?set the keystore password}"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
export RELEASE_KEY_PASSWORD="${RELEASE_KEY_PASSWORD:-$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD}"
jarsigner -sigalg SHA256withRSA -digestalg SHA-256 \
  -keystore "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" \
  -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD \
  -keypass:env RELEASE_KEY_PASSWORD \
  "$OUT" "$GODOT_ANDROID_KEYSTORE_RELEASE_USER" > /dev/null
# jarsigner exits 0 for an unsigned file too, so read its verdict.
verdict=$(jarsigner -verify "$OUT")
grep -q '^jar verified' <<< "$verdict" || { echo "signature check failed" >&2; exit 1; }
echo "Built $OUT (signed)"
