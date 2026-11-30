# Share-intent / picker UX on Horizon

Proton Drive on Quest accepts the usual Android share and deep-link entry points, but **Horizon OS panel focus and document pickers** make unattended `adb` automation unreliable for interactive pickers. Prefer the **FileProvider + `drive://` VIEW** path for scripts; use headset UI for manual shares.

Package: `me.proton.android.drive.quest`.

## Entry points

| Path | Unattended via adb? | Notes |
| --- | --- | --- |
| `drive://proton.me/upload/{userId}/files?uris=…&parentShareId=…&parentId=…` + patch `0003` | **Yes** | Stage file under app `cache/tmp`, expose via FileProvider `cache_tmp`, cold-start VIEW. Autostarts upload when parent folder is preset. |
| `ACTION_SEND` / `ACTION_SEND_MULTIPLE` with `content://…` EXTRA_STREAM | Partial | MainActivity accepts SEND; Horizon may still show confirm UI. Quest `/sdcard` paths are often **unreadable** to the app — use FileProvider URIs. |
| In-app document picker / `GET_CONTENT` / `OPEN_DOCUMENT` | **No** | Requires headset pointer confirm; uiautomator / `input tap` usually miss spatial panels. |
| Share sheet from another Quest app | Manual | User picks Proton Drive in the share target list. |

## Automated path (recommended for e2e)

`scripts/e2e-postlogin.sh` already implements the unattended upload:

1. Read `userId` / share / parent from `databases/db-drive` (`run-as`).
2. `run-as … mkdir -p cache/tmp` and write the probe file there (not `/sdcard`).
3. Build a `content://${PKG}.fileprovider/cache_tmp/<file>` URI.
4. Cold-start `am start -a VIEW -d 'drive://proton.me/upload/…'` on `MainActivity`.
5. Patch `0003` (`UploadToViewModel` autostart + `ProcessIntent` My-files preset) starts the upload without tapping Upload.

```bash
./scripts/e2e-postlogin.sh
# or the focused share/picker probe:
./scripts/e2e-share-intent.sh
```

Artifacts land under `downloads/e2e-postlogin-*` / `downloads/e2e-share-*` with `VERDICT.txt`.

## Manual headset steps (picker / share sheet)

1. Open Proton Drive → My files (must already be signed in).
2. Use **Upload** / **+** in the app and complete the Horizon document picker with controllers (confirm grants).
3. Or from Files / Photos / another app: **Share** → Proton Drive → choose destination folder → confirm.
4. Do not expect `adb shell input tap` or blank `uiautomator` dumps to finish picker dialogs — Horizon screencap is often black for panels.

## SEND probe caveats

A raw:

```bash
adb shell am start -a android.intent.action.SEND -t text/plain \
  --eu android.intent.extra.STREAM 'content://…' \
  -n me.proton.android.drive.quest/me.proton.android.drive.ui.MainActivity
```

may open Drive’s upload UI, but without patch `0003` parent preset + Autostart it still needs a headset confirm. File URIs under `/sdcard/…` frequently fail with permission / “cannot open” on Quest. Stick to FileProvider `cache_tmp` or the `drive://` deeplink used by e2e.

## Related

- Patch: `patches/0003-quest-unattended-upload-autostart.patch`
- Scripts: `e2e-postlogin.sh`, `e2e-share-intent.sh`
- SSO vs upload schemes: auth uses `protondrive://…/sso/login`; uploads use `drive://proton.me/…` ([sso-horizon.md](sso-horizon.md))
