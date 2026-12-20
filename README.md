# Mithka self-build

[Run the workflow](https://github.com/al-mithka/mithka/actions/workflows/self-build.yml) on `master`, select a target and download the artifact from the completed run. Artifacts expire after seven days. The artifact name includes the commit built from [iebb/mithka master](https://github.com/iebb/mithka/tree/master).

Every build passes `--dart-define=I_DONT_FUCKING_CARE_ABOUT_TOS=true`. This enables features covered by [Telegram API Terms §1.4](https://core.telegram.org/api/terms). Keep these builds for personal use and out of store distribution.

Telegram API ID and hash are blank. Use **Configure custom API** on the login screen to supply your own credentials on the device. No repository secrets are needed.

| Target | Artifact |
| --- | --- |
| `android-arm64` (default), `android-arm` | APK signed with the runner’s temporary debug key |
| `ios` | Unsigned IPA requiring signing before installation |
| `macos` | Ad hoc signed universal app in a ZIP |
| `linux-x64` | AppImage (run `chmod +x mithka-x64.AppImage` after extraction) |
| `windows-x64` | Portable app folder in the artifact ZIP |

The Android package uses the upstream application ID. A different signing key prevents in-place updates over official installations or builds from another runner.

The workflow runs manually and only uploads Actions artifacts. It has read-only repository access and never dispatches upstream release workflows.
