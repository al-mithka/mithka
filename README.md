# Mithka self-builds

[Download the latest build](https://github.com/al-mithka/mithka/releases/latest) · [Workflow runs](https://github.com/al-mithka/mithka/actions/workflows/self-build.yml) · [Upstream source](https://github.com/iebb/mithka)

These independent binaries enable `I_DONT_FUCKING_CARE_ABOUT_TOS=true`. Some features violate [Telegram API Terms §1.4](https://core.telegram.org/api/terms). These builds are separate from Mithka’s official store distribution.

**Telegram API credentials are blank.** Choose **Configure custom API** on the login screen to enter your own ID and hash on the device.

## Daily updates

At 03:17 UTC, GitHub Actions checks the versioned [upstream nightly branch](https://github.com/iebb/mithka/tree/nightly). It skips versions already published here. All targets build from the same commit, which is linked in the release notes. A release becomes visible after every package and the checksums have uploaded.

| Platform | Package |
| --- | --- |
| Android ARM64 and ARMv7 | APK signed with this repository’s dedicated key |
| Linux x64 | AppImage and zsync metadata |
| Windows x64 | Portable ZIP |
| macOS | Ad hoc signed universal app in a ZIP |
| iOS | Unsigned IPA requiring signing before installation |

Android, Linux and Windows check this repository for updates by default. Install Android builds from **Releases** to keep the same signing identity. They cannot update an official or debug-signed installation in place. Make the Linux AppImage executable before first launch.

The Android release certificate has SHA-256 fingerprint
`daa25eab225c97bd441d3bcadea91eb95da6097a8f39fb214ce9ce89684ad66f`.

## Build configuration

The workflow sets `MITHKA_UPDATE_REPOSITORY` to the current GitHub repository. To override it, set the Actions variable of that name to a public `owner/repo` path. The build passes the value to Flutter as a Dart define and to the AppImage packager through the environment. Publication always stays in this repository.

A manual single-target run builds upstream `master` and keeps the artifact for seven days. Android artifacts from the build job use a temporary debug key. Selecting `daily` runs the scheduled sync and publication process. A manual first publication uses upstream `master` if there are no published versions yet. Only the isolated publication job receives the Android signing secrets. No Telegram API keys are configured in Actions.
