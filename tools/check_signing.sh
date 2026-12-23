#!/usr/bin/env bash
# Checks the four signing values one by one and names the secret that looks wrong.
# Reads KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS and KEY_PASSWORD. Prints only the
# certificate's SHA-256 fingerprint, which is public in every signed build.
set -euo pipefail

fail() {
  echo "::error::$1"
  exit 1
}

for name in KEYSTORE_PASSWORD KEY_ALIAS KEY_PASSWORD; do
  [ -n "${!name:-}" ] || fail "RELEASE_$name is empty or not set"
done

dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
base64 -d <<< "$KEYSTORE_BASE64" > "$dir/ks" 2> /dev/null || fail "RELEASE_KEYSTORE_BASE64 is not valid base64"

if ! out=$(keytool -list -keystore "$dir/ks" -storepass:env KEYSTORE_PASSWORD 2>&1); then
  if grep -qi 'password' <<< "$out"; then
    fail "RELEASE_KEYSTORE_PASSWORD does not open the keystore"
  fi
  fail "RELEASE_KEYSTORE_BASE64 does not hold a keystore"
fi
keytool -list -keystore "$dir/ks" -storepass:env KEYSTORE_PASSWORD -alias "$KEY_ALIAS" > /dev/null 2>&1 \
  || fail "RELEASE_KEY_ALIAS is not in the keystore"
(cd "$dir" && echo test > f && jar cf t.jar f)
jarsigner -keystore "$dir/ks" -storepass:env KEYSTORE_PASSWORD -keypass:env KEY_PASSWORD "$dir/t.jar" "$KEY_ALIAS" > /dev/null 2>&1 \
  || fail "RELEASE_KEY_PASSWORD does not unlock the key"

echo "Signing secrets are fine. Certificate:"
keytool -list -v -keystore "$dir/ks" -storepass:env KEYSTORE_PASSWORD -alias "$KEY_ALIAS" 2> /dev/null | grep 'SHA256:'
