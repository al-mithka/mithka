#!/usr/bin/env bash
# Run from a fresh checkout of iebb/mithka. Never replace local credentials.
set -euo pipefail
target=${1:?Expected a build target}
export MITHKA_UPDATE_REPOSITORY="${MITHKA_UPDATE_REPOSITORY:-al-mithka/mithka}"
[[ "$MITHKA_UPDATE_REPOSITORY" =~ ^[A-Za-z0-9-]+/[A-Za-z0-9_.-]+$ ]] || exit 1
# Never silently ship an older upstream snapshot with the official update URL.
grep -Fq MITHKA_UPDATE_REPOSITORY lib/update/release_feed.dart
version=$(sed -nE 's/^version: +([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' pubspec.yaml)
test -n "$version"
base="dist/mithka-$version"
for file in lib/config/secrets.dart android/key.properties \
            android/app/google-services.json ios/Runner/GoogleService-Info.plist; do
  if [[ -e "$file" ]]; then
    echo "Use a clean checkout without $file" >&2
    exit 1
  fi
done
grep -Fq 'static const int apiId = 0;' lib/config/secrets_example.dart
grep -Fq "static const String apiHash = '';" lib/config/secrets_example.dart
cp lib/config/secrets_example.dart lib/config/secrets.dart

case "$target" in
  ios|macos)
    mkdir -p build/{ios,macos}/SourcePackages
    flutter config --enable-swift-package-manager
    ;;
esac
flutter pub get
git diff --exit-code -- pubspec.lock

defines=(--dart-define=I_DONT_FUCKING_CARE_ABOUT_TOS=true
         "--dart-define=MITHKA_UPDATE_REPOSITORY=$MITHKA_UPDATE_REPOSITORY")
flutter test --no-pub test/build_flags_test.dart test/message_history_gate_test.dart \
  test/release_feed_test.dart "${defines[@]}" --dart-define=EXPECT_TOS_VIOLATIONS=true

# Let flutter build regenerate plugin registrants without test-only dependencies.
args=(--release "${defines[@]}" "--dart-define=GIT_COMMIT=$(git rev-parse --short=8 HEAD)")
mkdir dist
case "$target" in
  android-arm64|android-arm)
    # Flutter 3.44.2 adds an ABI offset to split APKs. Keep the final
    # manifest version code identical to android/version-code.txt.
    version_code=$(bash scripts/android-version-code.sh)
    abi=arm64-v8a
    offset=2000
    if [[ "$target" == android-arm ]]; then
      abi=armeabi-v7a
      offset=1000
    fi
    scripts/build-tdjson-android.sh "$abi"
    python3 scripts/android-build.py apk "${args[@]}" --split-per-abi --target-platform "$target" \
      --build-number="$((version_code - offset))"
    apk="build/app/outputs/flutter-apk/app-$abi-release.apk"
    analyzer="$ANDROID_HOME/cmdline-tools/latest/bin/apkanalyzer"
    test "$("$analyzer" manifest version-code "$apk")" = "$version_code"
    python3 scripts/check-player.py "$apk"
    unzip -tq "$apk" "lib/$abi/libtdjson.so"
    cp "$apk" "$base-android-$abi.apk"
    ;;
  ios)
    scripts/build-tdjson-ios.sh
    flutter build ios "${args[@]}" --no-codesign --build-number="$(bash scripts/apple_ci_build_number.sh)"
    app=build/ios/iphoneos/Runner.app
    python3 scripts/check-player.py "$app"
    mkdir Payload
    ditto "$app" Payload/Runner.app
    ditto -c -k --keepParent Payload "$base-ios-unsigned.ipa"
    ;;
  macos)
    scripts/build-tdjson-desktop.sh macos native-libs/libtdjson.dylib universal
    flutter build macos "${args[@]}" --build-number="$(bash scripts/apple_ci_build_number.sh)"
    app=build/macos/Build/Products/Release/Mithka.app
    python3 scripts/check-player.py "$app"
    library="$app/Contents/Frameworks/libtdjson.dylib"
    install -m 0755 native-libs/libtdjson.dylib "$library"
    python3 scripts/prune-desktop-bundle.py macos "$app"
    codesign --force --sign - "$library"
    codesign --force --sign - --entitlements macos/Runner/Release.entitlements "$app"
    codesign --verify --deep --strict "$app"
    python3 scripts/verify-macos-media-bundle.py "$app"
    ditto -c -k --keepParent "$app" "$base-macos.zip"
    ;;
  linux-x64)
    scripts/build-tdjson-desktop.sh linux native-libs/libtdjson.so x64
    flutter build linux "${args[@]}" --target-platform=linux-x64
    bundle=build/linux/x64/release/bundle
    python3 scripts/check-player.py "$bundle"
    install -m 0755 native-libs/libtdjson.so "$bundle/lib/libtdjson.so"
    scripts/build-linux-appimage.sh x64 "$bundle" "$base-linux-x64.AppImage"
    scripts/test-linux-appimage.sh "$base-linux-x64.AppImage"
    ;;
  windows-x64)
    scripts/build-tdjson-desktop.sh windows native-libs/tdjson.dll x64
    export CL="${CL:-} /D_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS"
    flutter build windows "${args[@]}"
    bundle=build/windows/x64/runner/Release
    test -s "$bundle/mithka.exe"
    python scripts/check-player.py "$bundle"
    python scripts/prune-desktop-bundle.py windows "$bundle"
    cp native-libs/tdjson.dll "$bundle/"
    cp -R "$bundle" Mithka
    python -m zipfile -c "$base-windows-x64.zip" Mithka
    ;;
  *) echo "Unknown target: $target" >&2; exit 1 ;;
esac
