# Troubleshooting

| Symptom | Fix |
| --- | --- |
| `No Meta Quest device found` but `lsusb` shows Quest (`2833:5012` / `5013`) | Another `adb` server already claimed the headset (USB busy). Probe ports or set `ANDROID_ADB_SERVER_PORT` to the daemon that lists `product:eureka` / `model:Quest_3`, then re-run scripts. Optional: `export QUEST_SERIAL=…`. |
| `No Meta Quest device found` (no USB either) | Enable Developer Mode; wake headset; `adb kill-server && adb devices -l`; accept USB/wireless debug prompt |
| Only `offline` entries in `adb devices` | Headset asleep, wrong Wi‑Fi, or stale wireless ADB — reconnect USB or `adb connect <ip>:5555` after authorizing |
| Gradle cannot write SDK | Use writable `~/Android/Sdk` via `scripts/resolve-android-sdk.sh` (non-writable `/opt/android-sdk` is skipped) |
| Wrong password on Quest | Horizon keyboard mangling — `PROTON_PASSWORD='…' ./scripts/quest-enter-password.sh` |
| 2FA / SSO stuck | Complete TOTP on headset; SSO may need PC browser assist — see [sso-horizon.md](sso-horizon.md) |
| SSO callback never returns | `adb shell cmd package resolve-activity -d 'protondrive://account.proton.me/sso/login'` must hit `LoginSsoActivity`; reinstall Quest APK; run `./scripts/e2e-sso-horizon.sh` |
| Build OOM / Gradle fails on JDK 27 | Ensure `JAVA_HOME` points at **JDK 17**; check `org.gradle.jvmargs` memory |
| App not in library | Confirm `com.oculus.supportedDevices` patch applied; reinstall Quest APK |
| `e2e-postlogin` fails on Login UI | Sign in on the headset first, then re-run |
| Upload via adb `SEND` stuck | Horizon picker often blocks automation — use FileProvider + `drive://` path in `e2e-postlogin.sh` / `e2e-share-intent.sh` (patch `0003`); see [share-intent-picker.md](share-intent-picker.md) |
| Screencap black / empty UI dump | Expected on Horizon spatial panels; trust `VERDICT.txt` + Drive DB summaries under `downloads/` |
| Want theater-size panel | Use Horizon window **More options → Focus** (OS chrome; not an in-app menu) |
| Find downloaded files | Nav drawer **Available offline** (upstream Offline), not a separate Focus entry |
