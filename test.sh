#!/usr/bin/env bash
# Exercise sync and publication offline. No credentials or GitHub access needed.
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
cat > gh <<'STUB'
#!/usr/bin/env bash
set -eu
case "$1 $2" in
  "api repos/iebb/mithka/commits/"*) echo "$SOURCE_SHA" ;;
  "api repos/iebb/mithka/contents/pubspec.yaml"*) echo "version: $VERSION+315" ;;
  "api repos/iebb/mithka/contents/lib/update/release_feed.dart"*) echo MITHKA_UPDATE_REPOSITORY ;;
  "api repos/$GITHUB_REPOSITORY/releases"*) echo "${PUBLISHED:-}" ;;
  'release view') exit 1 ;;
  'release '*) echo "$*" >> "$LOG" ;;
  *) exit 1 ;;
esac
STUB
chmod +x gh
export PATH="$work:$PATH" LOG="$work/log" GITHUB_OUTPUT="$work/output"
export VERSION=1.23.4 SOURCE_SHA=0123456789abcdef0123456789abcdef01234567
export GITHUB_REPOSITORY=sample/builds GITHUB_SHA="$SOURCE_SHA"
export MITHKA_UPDATE_REPOSITORY="$GITHUB_REPOSITORY"
bash "$root/sync.sh" daily
grep -Fxq "sha=$SOURCE_SHA" output
grep -Fxq "version=$VERSION" output
sed -n 's/^targets=//p' output | jq -e 'length == 6' >/dev/null
PUBLISHED="v$VERSION" bash "$root/sync.sh" daily
grep -Fxq 'skip=true' output
bash "$root/sync.sh" windows-x64
grep -Fxq 'targets=["windows-x64"]' output

mkdir packages
cp "$root/LICENSE" .
base="packages/mithka-$VERSION"
for suffix in android-arm64-v8a.apk android-armeabi-v7a.apk ios-unsigned.ipa \
              macos.zip linux-x64.AppImage windows-x64.zip; do
  echo fixture > "$base-$suffix"
done
if bash "$root/publish.sh" 2>/dev/null || [[ -e "$LOG" ]]; then exit 1; fi
echo "Filename: mithka-$VERSION-linux-x64.AppImage" > "$base-linux-x64.AppImage.zsync"
bash "$root/publish.sh"
(cd packages && sha256sum -c SHA256SUMS)
grep -q "^release create v$VERSION --draft " "$LOG"
grep -q "^release upload v$VERSION .*SHA256SUMS " "$LOG"
grep -q "^release edit v$VERSION --draft=false --latest" "$LOG"
