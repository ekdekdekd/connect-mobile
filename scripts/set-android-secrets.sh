#!/usr/bin/env bash
# Puts the Android signing key on GitHub. Run it yourself, signed in to gh as
# an account that can manage the repository. Nothing secret is printed.
set -euo pipefail
cd "$(dirname "$0")/../android"
repo=ekdekdekd/connect-mobile

prop() { sed -n "s/^$1=//p" key.properties | tr -d '\r'; }
keystore="$(prop storeFile)"
[ -f "$keystore" ] || keystore="app/$keystore"
[ -f "$keystore" ] || { echo "Keystore not found next to android/key.properties"; exit 1; }

# A different key would stop installed apps from updating, so never replace one.
existing="$(gh secret list -R "$repo" --json name --jq '.[].name')"
if grep -q '^ANDROID_KEYSTORE_BASE64$' <<<"$existing"; then
  echo "ANDROID_KEYSTORE_BASE64 is already set on $repo. Nothing changed."
  exit 1
fi

base64 < "$keystore" | gh secret set ANDROID_KEYSTORE_BASE64 -R "$repo"
printf '%s' "$(prop storePassword)" | gh secret set ANDROID_KEYSTORE_PASSWORD -R "$repo"
printf '%s' "$(prop keyAlias)" | gh secret set ANDROID_KEY_ALIAS -R "$repo"
printf '%s' "$(prop keyPassword)" | gh secret set ANDROID_KEY_PASSWORD -R "$repo"
echo "Done. Push to main, or re-run the Android release workflow, for a signed APK."
