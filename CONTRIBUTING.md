# Contributing

1. Keep Quest packaging focused: install scripts, patches, docs.
2. Do not commit Proton Drive LFS media, secrets, or unsigned mystery APKs.
3. Any change that copies or modifies Proton Drive Android sources must remain GPL-3.0-or-later.
4. Run `./scripts/e2e-quest.sh` against a real Quest when touching launch/install paths; for auth/upload/Focus also run `e2e-sso-horizon.sh`, `e2e-focus.sh`, `e2e-postlogin.sh`, and/or `e2e-share-intent.sh`.
5. Conventional commits: `feat`, `fix`, `docs`, `chore`, `test`.
6. File bugs / features / docs gaps with the GitHub issue templates under `.github/ISSUE_TEMPLATE/` (include Quest model, `adb devices -l` serial, `ANDROID_ADB_SERVER_PORT` if non-default, flavor/APK path, and relevant logcat when possible).

By contributing you agree your patch is licensed under GPL-3.0-or-later.
