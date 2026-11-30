#!/usr/bin/env bash
# Probe SSO deep-link ownership + Custom Tabs on Quest (no account secrets).
# Full IdP completion often needs PC assist — see docs/sso-horizon.md.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SERIAL="$("$ROOT/scripts/quest-device.sh")"
PKG="${PROTON_PKG:-$("$ROOT/scripts/proton-pkg.sh" "$SERIAL")}"
OUT="$ROOT/downloads/e2e-sso-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"
SSO_URI='protondrive://account.proton.me/sso/login'

echo "== Device =="
adb -s "$SERIAL" shell getprop ro.product.model | tee "$OUT/model.txt"
echo "serial=$SERIAL" | tee "$OUT/serial.txt"
echo "package=$PKG" | tee "$OUT/package.txt"
echo "ANDROID_ADB_SERVER_PORT=${ANDROID_ADB_SERVER_PORT:-5037}" | tee -a "$OUT/serial.txt"

echo "== Package installed =="
adb -s "$SERIAL" shell pm path "$PKG" | tee "$OUT/package-path.txt"

echo "== Resolve SSO callback ($SSO_URI) =="
adb -s "$SERIAL" shell cmd package resolve-activity -a android.intent.action.VIEW \
  -d "$SSO_URI" | tee "$OUT/resolve-sso.txt"
if ! rg -q 'LoginSsoActivity' "$OUT/resolve-sso.txt"; then
  echo "FAIL: protondrive://…/sso/login does not resolve to LoginSsoActivity" >&2
  echo "FAIL" > "$OUT/VERDICT.txt"
  exit 1
fi
if ! rg -q "$PKG" "$OUT/resolve-sso.txt"; then
  echo "FAIL: SSO callback not owned by $PKG" >&2
  echo "FAIL" > "$OUT/VERDICT.txt"
  exit 1
fi

echo "== LoginSsoActivity component =="
adb -s "$SERIAL" shell dumpsys package "$PKG" \
  | rg -n 'LoginSsoActivity|protondrive|/sso/login|screenOrientation' \
  | head -60 | tee "$OUT/sso-component.txt"

echo "== CustomTabsService providers =="
adb -s "$SERIAL" shell cmd package query-services \
  -a android.support.customtabs.action.CustomTabsService 2>&1 \
  | tee "$OUT/custom-tabs.txt" || true
if rg -qi 'com\.oculus\.browser|CustomTabsConnectionService' "$OUT/custom-tabs.txt"; then
  CTABS="PASS (Oculus Browser CustomTabsService present)"
else
  CTABS="WARN (no Oculus CustomTabsService in query; Core may use ProtonWebView)"
fi

echo "== Optional: bring LoginSsoActivity to foreground (no credentials typed) =="
adb -s "$SERIAL" shell am start -a android.intent.action.VIEW \
  -d "$SSO_URI" \
  -n "$PKG/me.proton.core.auth.presentation.ui.LoginSsoActivity" \
  2>&1 | tee "$OUT/launch-sso.txt" || true
sleep 3
adb -s "$SERIAL" shell dumpsys activity activities > "$OUT/activity-raw.txt"
rg -n 'LoginSso|protondrive|drive\.quest|topResumedActivity' "$OUT/activity-raw.txt" \
  | head -40 | tee "$OUT/activity.txt" || true

echo "== Recent SSO-related logcat =="
adb -s "$SERIAL" logcat -d -t 300 \
  | rg -i 'LoginSso|sso/login|protondrive://|CustomTab|ProtonWebView|IsSso' \
  | tee "$OUT/logcat-sso.txt" | tail -40 || true

cat > "$OUT/VERDICT.txt" <<EOF
SSO_RESOLVE: PASS (LoginSsoActivity owns $SSO_URI for $PKG)
CUSTOM_TABS: $CTABS
IDP_HANDOFF: MANUAL (complete IdP in headset WebView/Custom Tab or via Quest Link/cast + keyboard; see docs/sso-horizon.md)
EMAIL_PASSWORD: preferred primary path on Horizon
ARTIFACTS: $OUT
EOF
cat "$OUT/VERDICT.txt"
echo "E2E SSO artifacts: $OUT"
