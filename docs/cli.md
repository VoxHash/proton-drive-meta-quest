# CLI

All scripts require a Quest with `adb` state `device`. Prefer USB Quest 3 (`eureka`). If `lsusb` shows the headset but default `adb devices` does not, set `ANDROID_ADB_SERVER_PORT` (see [configuration.md](configuration.md)).

| Script | Purpose |
| --- | --- |
| `scripts/fetch-android-drive.sh` | Clone / update GPL upstream checkout |
| `scripts/apply-quest-patch.sh` | Apply `patches/0001`–`0004` |
| `scripts/build-from-source.sh` | `assembleQuestDebug` → prints APK path |
| `scripts/install-quest.sh` | Build (optional) + install + launch |
| `scripts/launch-quest.sh` | Start `MainActivity` |
| `scripts/e2e-quest.sh` | Install-time e2e: package + auth/MainActivity |
| `scripts/e2e-postlogin.sh` | Authenticated browse / download / upload VERDICT |
| `scripts/e2e-focus.sh` | Focus menu/deeplink → Offline + APK string VERDICT |
| `scripts/e2e-sso-horizon.sh` | SSO deep-link resolve + Custom Tabs probe |
| `scripts/e2e-share-intent.sh` | SEND filter + FileProvider `drive://` upload probe |
| `scripts/quest-enter-password.sh` | Type `PROTON_PASSWORD` into focused field |
| `scripts/quest-device.sh` | Resolve Quest serial (`QUEST_SERIAL` override) |
| `scripts/proton-pkg.sh` | Resolve installed package id |
| `scripts/resolve-android-sdk.sh` | Writable SDK path for Gradle |

Examples: [example-01](examples/example-01.md), [example-02](examples/example-02.md).
