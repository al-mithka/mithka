#!/usr/bin/env bash
# Sign only on an isolated runner, after all builds have completed.
set -euo pipefail
umask 077
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
printf '%s' "$SIGNING_KEY_B64" | base64 -d > "$work/signing.p12"
unset SIGNING_KEY_B64
signer=$(find "$ANDROID_HOME/build-tools" -type f -name apksigner | sort -V | tail -1)
test -x "$signer"
for abi in arm64-v8a armeabi-v7a; do
  apk="packages/mithka-$VERSION-android-$abi.apk"
  test -s "$apk"
  "$signer" sign --ks "$work/signing.p12" --ks-type PKCS12 --ks-key-alias selfbuild \
    --ks-pass env:SIGNING_PASSWORD --out "$work/signed.apk" "$apk"
  "$signer" verify "$work/signed.apk"
  mv "$work/signed.apk" "$apk"
done
