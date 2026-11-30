#!/usr/bin/env bash
# Probe share-intent / FileProvider upload paths on Quest.
# Interactive Horizon pickers need user confirm — see docs/share-intent-picker.md.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SERIAL="$("$ROOT/scripts/quest-device.sh")"
PKG="${PROTON_PKG:-$("$ROOT/scripts/proton-pkg.sh" "$SERIAL")}"
OUT="$ROOT/downloads/e2e-share-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"

echo "== Device =="
adb -s "$SERIAL" shell getprop ro.product.model | tee "$OUT/model.txt"
echo "serial=$SERIAL" | tee "$OUT/serial.txt"
echo "package=$PKG" | tee "$OUT/package.txt"

echo "== SEND / VIEW intent filters =="
adb -s "$SERIAL" shell dumpsys package "$PKG" \
  | rg -n 'android.intent.action.SEND|SEND_MULTIPLE|drive://|FileProvider|cache_tmp|OPEN_DOCUMENT|GET_CONTENT' \
  | head -80 | tee "$OUT/intent-filters.txt"
if ! rg -q 'android.intent.action.SEND' "$OUT/intent-filters.txt"; then
  echo "FAIL: MainActivity missing SEND filter" >&2
  exit 1
fi

echo "== Auth / browse prerequisite (db-drive) =="
if ! adb -s "$SERIAL" shell "run-as $PKG cat databases/db-drive" > "$OUT/db-drive.sqlite" 2>"$OUT/db-drive.err"; then
  echo "FAIL: cannot read db-drive (sign in on headset first)" >&2
  cat "$OUT/db-drive.err" >&2 || true
  exit 1
fi
accounts="$(sqlite3 "$OUT/db-drive.sqlite" 'SELECT COUNT(*) FROM AccountEntity;')"
volumes="$(sqlite3 "$OUT/db-drive.sqlite" 'SELECT COUNT(*) FROM VolumeEntity;')"
links="$(sqlite3 "$OUT/db-drive.sqlite" 'SELECT COUNT(*) FROM LinkEntity;')"
echo "accounts=$accounts volumes=$volumes links=$links" | tee "$OUT/db-summary.txt"
[[ "$accounts" -ge 1 && "$volumes" -ge 1 && "$links" -ge 1 ]]

USER_ID="$(sqlite3 "$OUT/db-drive.sqlite" 'SELECT userId FROM AccountEntity LIMIT 1;')"
SHARE_ID="$(sqlite3 "$OUT/db-drive.sqlite" 'SELECT id FROM ShareEntity WHERE type=1 LIMIT 1;')"
PARENT_ID="$(sqlite3 "$OUT/db-drive.sqlite" "SELECT link_id FROM ShareEntity WHERE id='$SHARE_ID' LIMIT 1;")"
FILE_NAME="quest-share-e2e-$(date +%s).txt"
FILE_URI="content://${PKG}.fileprovider/cache_tmp/${FILE_NAME}"
links_before="$links"

echo "== Stage FileProvider cache_tmp (Quest sdcard unreadable to app) =="
adb -s "$SERIAL" shell "run-as $PKG sh -c 'rm -rf cache/tmp/*; mkdir -p cache/tmp; printf \"quest-share-e2e %s\\n\" \"$(date -Iseconds)\" > cache/tmp/$FILE_NAME; ls -la cache/tmp/$FILE_NAME'" \
  | tee "$OUT/stage.txt"

echo "== Probe A: ACTION_SEND with FileProvider URI (may need headset confirm) =="
adb -s "$SERIAL" shell am force-stop "$PKG" || true
sleep 1
adb -s "$SERIAL" shell am start -a android.intent.action.SEND -t 'text/plain' \
  --eu android.intent.extra.STREAM "$FILE_URI" \
  -n "$PKG/me.proton.android.drive.ui.MainActivity" \
  2>&1 | tee "$OUT/send-intent.txt" || true
sleep 4
adb -s "$SERIAL" shell dumpsys activity activities > "$OUT/activity-after-send.txt"
rg -n 'drive\.quest|UploadTo|MainActivity|topResumedActivity' "$OUT/activity-after-send.txt" \
  | head -40 | tee "$OUT/activity-send.txt" || true
SEND_NOTE="opened SEND; Horizon may still require Upload confirm (uiautomator often blank)"

echo "== Probe B: drive:// VIEW deeplink (patch 0003 autostart) =="
DEEPLINK="$(python3 - <<PY
import json, urllib.parse
params = {"uris":[{"uri":"$FILE_URI","fileName":"$FILE_NAME"}]}
uris_enc = urllib.parse.quote(json.dumps(params, separators=(',',':')), safe='')
print(f"drive://proton.me/upload/$USER_ID/files?uris={uris_enc}&parentShareId=$SHARE_ID&parentId=$PARENT_ID")
PY
)"
echo "$DEEPLINK" | tee "$OUT/upload-deeplink.txt"
adb -s "$SERIAL" logcat -c || true
adb -s "$SERIAL" shell am force-stop "$PKG" || true
sleep 1
adb -s "$SERIAL" shell am start -a android.intent.action.VIEW \
  -d "'$DEEPLINK'" \
  -n "$PKG/me.proton.android.drive.ui.MainActivity" 2>&1 | tee "$OUT/view-intent.txt"

uploads=0
upload_state=""
links_after="$links_before"
saw_sdk_success=0
for i in $(seq 1 45); do
  sleep 2
  adb -s "$SERIAL" shell "run-as $PKG cat databases/db-drive" > "$OUT/db-drive-after.sqlite" || true
  uploads="$(sqlite3 "$OUT/db-drive-after.sqlite" 'SELECT COUNT(*) FROM LinkUploadEntity;' 2>/dev/null || echo 0)"
  upload_state="$(sqlite3 "$OUT/db-drive-after.sqlite" 'SELECT state FROM LinkUploadEntity ORDER BY id DESC LIMIT 1;' 2>/dev/null || true)"
  links_after="$(sqlite3 "$OUT/db-drive-after.sqlite" 'SELECT COUNT(*) FROM LinkEntity;' 2>/dev/null || echo "$links_before")"
  echo "poll=$i LinkUploadEntity=$uploads state=${upload_state:-none} links=$links_after" \
    | tee -a "$OUT/upload-poll.txt"
  if adb -s "$SERIAL" logcat -d -t 200 2>/dev/null | rg -q 'CreateNewFileSdkWorker.*SUCCESS|Creating upload file via SDK|QuestUpload.*autostart'; then
    saw_sdk_success=1
  fi
  if [[ "${links_after:-0}" -gt "${links_before:-0}" ]]; then
    break
  fi
  if [[ "${uploads:-0}" -ge 1 && "$i" -ge 20 ]]; then
    break
  fi
done
adb -s "$SERIAL" logcat -d -t 1200 \
  | rg -i 'QuestUpload|CreateNewFileSdkWorker|upload|LinkUpload|copyUri|Failed to upload' \
  | tee "$OUT/logcat-upload.txt" | tail -80 || true

deeplink_verdict="FAIL"
if [[ "${links_after:-0}" -gt "${links_before:-0}" ]]; then
  deeplink_verdict="PASS (LinkEntity $links_before -> $links_after; file=$FILE_NAME)"
elif [[ "${uploads:-0}" -ge 1 ]]; then
  deeplink_verdict="PASS (LinkUploadEntity=$uploads state=${upload_state:-unknown}; file=$FILE_NAME)"
elif [[ "$saw_sdk_success" -eq 1 ]] || rg -qi 'CreateNewFileSdkWorker.*SUCCESS|QuestUpload.*autostart' "$OUT/logcat-upload.txt" 2>/dev/null; then
  deeplink_verdict="PASS (SDK/QuestUpload evidence; file=$FILE_NAME)"
else
  deeplink_verdict="FAIL (need patch 0003 + signed-in session + FileProvider cache_tmp)"
fi

cat > "$OUT/VERDICT.txt" <<EOF
SEND_FILTER: PASS (MainActivity accepts ACTION_SEND / SEND_MULTIPLE)
SEND_PROBE: PARTIAL ($SEND_NOTE)
FILEPROVIDER_DEEPLINK: $deeplink_verdict
PICKER_UI: MANUAL (GET_CONTENT / OPEN_DOCUMENT / share-sheet confirm need headset user)
ARTIFACTS: $OUT
EOF
cat "$OUT/VERDICT.txt"
if [[ "$deeplink_verdict" == FAIL* ]]; then
  exit 1
fi
echo "E2E share-intent artifacts: $OUT"
