#!/usr/bin/env bash
set -euo pipefail
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
[[ "$SOURCE_SHA" =~ ^[a-f0-9]{40}$ ]]
tag="v$VERSION"
cd packages
files=()
for suffix in android-arm64-v8a.apk android-armeabi-v7a.apk ios-unsigned.ipa \
              macos.zip linux-x64.AppImage linux-x64.AppImage.zsync windows-x64.zip; do
  file="mithka-$VERSION-$suffix"
  test -s "$file" || { echo "Missing $file" >&2; exit 1; }
  files+=("$file")
done
grep -aFxq "Filename: mithka-$VERSION-linux-x64.AppImage" "mithka-$VERSION-linux-x64.AppImage.zsync"
sha256sum "${files[@]}" > SHA256SUMS
notes="Independent self-build of [Mithka $VERSION](https://github.com/iebb/mithka/commit/$SOURCE_SHA).
Telegram API credentials are blank. The section 1.4 self-build flag is enabled.
Update repository: $MITHKA_UPDATE_REPOSITORY. The iOS package requires signing."
# Only expose the version to update checks after every asset is uploaded.
if draft=$(gh release view "$tag" --json isDraft --jq .isDraft); then
  [[ "$draft" == true ]] || { echo "$tag already published"; exit 0; }
else
  gh release create "$tag" --draft --target "$GITHUB_SHA" \
    --title "Mithka $VERSION · self-build" --notes "$notes"
fi
gh release upload "$tag" "${files[@]}" SHA256SUMS ../LICENSE --clobber
gh release edit "$tag" --draft=false --latest --notes "$notes"
