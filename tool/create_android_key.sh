#!/bin/sh
# Creates the Android signing key, once, and saves it as GitHub secrets for the
# Android workflow. Keep a backup of ~/.tensiosnap: GitHub cannot show a secret
# again, and without this key the installed app can no longer be updated.
set -eu
cd "$(dirname "$0")/.."
dir=$HOME/.tensiosnap
key=$dir/release.keystore
password=$dir/password.txt
umask 077

if [ -f "$key" ]; then
  echo "Using the existing key in $dir"
else
  mkdir -p "$dir"
  openssl rand -hex 24 > "$password"
  keytool -genkeypair -keystore "$key" -storetype PKCS12 -alias tensiosnap \
    -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=TensioSnap" \
    -storepass:file "$password"
fi

base64 < "$key" | gh secret set ANDROID_KEYSTORE_BASE64
tr -d '\n' < "$password" | gh secret set ANDROID_KEYSTORE_PASSWORD
gh secret list
echo "Done. Now back up $dir"
