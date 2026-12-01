# Example 02 — E2E checklist

```bash
# If Quest is missing from default adb but present on another daemon:
# export ANDROID_ADB_SERVER_PORT=5255   # example — use the port that lists Quest_3
./scripts/e2e-quest.sh
./scripts/e2e-sso-horizon.sh   # SSO resolve + Custom Tabs (no secrets)
# After login on headset:
./scripts/e2e-focus.sh         # Focus menu/deeplink → Offline (patch 0004)
./scripts/e2e-postlogin.sh
./scripts/e2e-share-intent.sh
# Confirms MainActivity (not Login), Account/Volume/Link rows in db-drive,
# FileDownloadEntity and/or thumbnail.dec cache, and unattended upload via
# FileProvider cache_tmp + drive:// VIEW (patch 0003).
# Horizon screencap is often black — trust VERDICT.txt + db-browse-summary.txt.
ls downloads/e2e-*/VERDICT.txt downloads/e2e-postlogin-*/VERDICT.txt \
   downloads/e2e-focus-*/VERDICT.txt downloads/e2e-sso-*/VERDICT.txt \
   downloads/e2e-share-*/VERDICT.txt
```
