# Configuration

| Name | Default | Description |
| --- | --- | --- |
| `QUEST_SERIAL` | auto via `scripts/quest-device.sh` | ADB serial for the headset (USB Quest 3 / `eureka` preferred). Scripts always use `adb -s`. |
| `ANDROID_ADB_SERVER_PORT` | `5037` | ADB server port. Required when another process already claimed the Quest on a non-default port (common with multiple `adb` daemons). |
| `JAVA_HOME` | `~/.local/jvm/jdk-17…` | **JDK 17** for Gradle (system JDK 21+ alone is often not enough for this Android tree) |
| `ANDROID_HOME` / `ANDROID_SDK_ROOT` | resolved by `scripts/resolve-android-sdk.sh` | Must be a **writable** SDK (platforms / build-tools). Non-writable installs such as `/opt/android-sdk` are skipped when `~/Android/Sdk` exists. |
| `PROTON_PKG` | auto via `scripts/proton-pkg.sh` | Override package id; default prefers `me.proton.android.drive.quest`, then legacy `me.proton.android.drive` |
| `PROTON_PASSWORD` | unset | Used only by `scripts/quest-enter-password.sh` to type into the focused password field |

Build scripts (`build-from-source.sh`, `fetch-android-drive.sh`) source `scripts/resolve-android-sdk.sh` and write `sdk.dir` into `local.properties`.

**Host deps:** `adb` on PATH, Developer Mode on the Quest, network access to clone/build ProtonDriveApps/android-drive. With several USB Android devices, rely on `quest-device.sh` + `adb -s` (never bare `adb install`/`adb shell` against an ambiguous default).

Auth scheme (`core_app_scheme`) remains `protondrive` even with the `.quest` applicationId suffix — see [sso-horizon.md](sso-horizon.md).
