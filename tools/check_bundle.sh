#!/usr/bin/env bash
# Prints and checks what Google Play reads from the bundle: signature, package, version, target
# SDK, permissions and 16 KB library alignment. Needs a JDK, readelf and curl.
# Works in build/check, which git ignores. Usage: tools/check_bundle.sh <file.aab>
set -euo pipefail
aab=$(realpath "$1")
cd "$(dirname "$0")/.."
BUNDLETOOL=1.18.1
BUNDLETOOL_SHA256=675786493983787ffa11550bdb7c0715679a44e1643f3ff980a529e9c822595c

dir=build/check
mkdir -p "$dir"
bad=0
check() {
  if [ "$2" = "$3" ]; then echo "ok    $1: $2"; else echo "WRONG $1: $2, expected $3"; bad=1; fi
}

curl -fsSL -o "$dir/bundletool.jar" "https://github.com/google/bundletool/releases/download/$BUNDLETOOL/bundletool-all-$BUNDLETOOL.jar"
echo "$BUNDLETOOL_SHA256  $dir/bundletool.jar" | sha256sum -c --quiet
java -jar "$dir/bundletool.jar" validate --bundle="$aab" > /dev/null
echo "ok    bundletool validate"
java -jar "$dir/bundletool.jar" dump manifest --bundle="$aab" > "$dir/manifest.xml"
attr() { grep -o "$1=\"[^\"]*\"" "$dir/manifest.xml" | head -1 | cut -d'"' -f2 || true; }

verdict=$(jarsigner -verify "$aab" 2> /dev/null || true)
check "signature" "$(grep -o '^jar [a-z ]*' <<< "$verdict" | head -1)" "jar verified"
keytool -printcert -jarfile "$aab" 2> /dev/null | grep -E 'Owner:|SHA256:'
check "package" "$(attr ' package')" "$(grep '^package/unique_name=' export_presets.cfg | sort -u | cut -d'"' -f2)"
check "version name" "$(attr versionName)" "$(grep '^config/version=' project.godot | cut -d'"' -f2)"
check "version code" "$(attr versionCode)" "$(grep '^version/code=' export_presets.cfg | sort -u | cut -d= -f2)"
check "target SDK" "$(attr targetSdkVersion)" "36"
echo "      minimum SDK: $(attr minSdkVersion)"
echo "      debuggable: $(attr debuggable)"
perms=$(grep -o '<uses-permission[^>]*' "$dir/manifest.xml" | grep -o 'name="[^"]*"' | cut -d'"' -f2 | sort | tr '\n' ' ')
check "permissions" "${perms% }" "android.permission.VIBRATE"

for lib in libc++_shared.so libgodot_android.so; do
  unzip -p "$aab" "base/lib/arm64-v8a/$lib" > "$dir/$lib"
  align=$(readelf -lW "$dir/$lib" | awk '/LOAD/ {print $NF}' | sort -u | tr '\n' ' ')
  check "16 KB $lib" "${align% }" "0x4000"
done
unzip -l "$aab" 'base/lib/*'
java -jar "$dir/bundletool.jar" dump config --bundle="$aab" | grep -i 'alignment' || true
exit "$bad"
