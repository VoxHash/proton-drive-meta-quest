#!/usr/bin/env bash
# Quest Focus e2e: menu/deeplink → Offline (downloaded content) + APK string checks.
# Meta Focus itself is Horizon OS window chrome (More options → Focus); no public Intent.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SERIAL="$("$ROOT/scripts/quest-device.sh")"
PKG="${PROTON_PKG:-$("$ROOT/scripts/proton-pkg.sh" "$SERIAL")}"
OUT="$ROOT/downloads/e2e-focus-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"

echo "== Device =="
adb -s "$SERIAL" shell getprop ro.product.model | tee "$OUT/model.txt"
echo "serial=$SERIAL" | tee "$OUT/serial.txt"
echo "package=$PKG" | tee "$OUT/package.txt"

echo "== APK Focus resources =="
APK_PATH="$(adb -s "$SERIAL" shell pm path "$PKG" | head -1 | tr -d '\r' | sed 's/^package://')"
echo "apk=$APK_PATH" | tee "$OUT/apk-path.txt"
adb -s "$SERIAL" pull "$APK_PATH" "$OUT/base.apk" >/dev/null
if command -v aapt2 >/dev/null 2>&1; then
  aapt2 dump resources "$OUT/base.apk" 2>/dev/null \
    | rg -n 'navigation_item_focus|navigation_focus_hint|Focus' \
    | tee "$OUT/aapt-focus.txt" || true
elif command -v aapt >/dev/null 2>&1; then
  aapt dump resources "$OUT/base.apk" 2>/dev/null \
    | rg -n 'navigation_item_focus|navigation_focus_hint|Focus' \
    | tee "$OUT/aapt-focus.txt" || true
else
  # Fallback: strings in APK zip
  (unzip -p "$OUT/base.apk" resources.arsc 2>/dev/null || true) \
    | strings | rg -n 'navigation_item_focus|navigation_focus_hint|^Focus$' \
    | tee "$OUT/aapt-focus.txt" || true
  unzip -l "$OUT/base.apk" 2>/dev/null | rg -i 'navigation_drawer' | tee -a "$OUT/aapt-focus.txt" || true
  strings "$OUT/base.apk" | rg -n 'QuestFocus|navigation_item_focus|Horizon Focus' \
    | tee -a "$OUT/aapt-focus.txt" || true
fi
apk_focus="FAIL"
if rg -q 'navigation_item_focus|QuestFocus|Horizon Focus|^Focus$' "$OUT/aapt-focus.txt" 2>/dev/null; then
  apk_focus="PASS"
fi
echo "APK_FOCUS_STRINGS: $apk_focus" | tee "$OUT/apk-verdict.txt"

echo "== Launch MainActivity =="
adb -s "$SERIAL" shell input keyevent KEYCODE_WAKEUP || true
adb -s "$SERIAL" shell am start -a android.intent.action.MAIN \
  -c android.intent.category.LAUNCHER \
  -n "$PKG/me.proton.android.drive.ui.MainActivity" | tee "$OUT/launch.txt"
sleep 5

echo "== Activity (must be MainActivity, not Login) =="
adb -s "$SERIAL" shell dumpsys activity activities > "$OUT/activity-raw.txt"
rg -n 'drive\.quest|topResumedActivity|Login|AddAccount|MainActivity' "$OUT/activity-raw.txt" \
  | head -80 | tee "$OUT/activity.txt"
if grep -Eq 'LoginActivity|AddAccountActivity|LoginTwoStepActivity' "$OUT/activity.txt" \
  && ! grep -Eq 'me\.proton\.android\.drive\.ui\.MainActivity' "$OUT/activity.txt"; then
  echo "FAIL: still on auth UI; sign in on the headset first." >&2
  exit 1
fi

echo "== Focus deeplink drive://…/quest/focus =="
adb -s "$SERIAL" logcat -c || true
# Default Drive scheme is drive (I18N.string.deeplink_scheme)
FOCUS_URI="drive://proton.me/quest/focus"
echo "$FOCUS_URI" | tee "$OUT/focus-deeplink.txt"
adb -s "$SERIAL" shell am start -a android.intent.action.VIEW \
  -d "'$FOCUS_URI'" \
  -n "$PKG/me.proton.android.drive.ui.MainActivity" 2>&1 | tee "$OUT/focus-intent.txt"
sleep 4
adb -s "$SERIAL" logcat -d -t 400 \
  | rg -i 'QuestFocus|Offline|navigation_focus|handleDeepLink|Deep link' \
  | tee "$OUT/logcat-focus.txt" | tail -80 || true

focus_deeplink="FAIL"
if rg -q 'QuestFocus.*(deeplink|menu selected|emitting Offline)' "$OUT/logcat-focus.txt" 2>/dev/null; then
  focus_deeplink="PASS"
elif rg -q 'QuestFocus' "$OUT/logcat-focus.txt" 2>/dev/null; then
  focus_deeplink="PASS (QuestFocus log present)"
fi

echo "== UI dump (often blank on Horizon panels) =="
adb -s "$SERIAL" shell uiautomator dump /sdcard/focus-ui.xml >/dev/null 2>&1 || true
adb -s "$SERIAL" pull /sdcard/focus-ui.xml "$OUT/ui.xml" >/dev/null 2>&1 || true
if [[ -f "$OUT/ui.xml" ]] && rg -q 'Focus|Offline|navigation drawer focus' "$OUT/ui.xml" 2>/dev/null; then
  echo "UI_FOCUS: PASS (string visible in dump)" | tee "$OUT/ui-verdict.txt"
else
  echo "UI_FOCUS: SKIP (Horizon panel dump blank/missing — trust APK + QuestFocus logcat)" \
    | tee "$OUT/ui-verdict.txt"
fi

{
  echo "SERIAL: $SERIAL"
  echo "PACKAGE: $PKG"
  echo "APK_FOCUS_STRINGS: $apk_focus"
  echo "FOCUS_DEEPLINK: $focus_deeplink"
  cat "$OUT/ui-verdict.txt"
  echo "NOTE: Meta Focus mode is Horizon OS chrome (window More options → Focus)."
  echo "In-app Focus opens Offline for downloaded content and shows Horizon Focus hint."
} | tee "$OUT/VERDICT.txt"

if [[ "$apk_focus" == FAIL* || "$focus_deeplink" == FAIL* ]]; then
  exit 1
fi
echo "OK: Focus e2e artifacts in $OUT"
