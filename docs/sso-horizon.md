# SSO on Meta Quest (Horizon OS)

Email/password sign-in on Quest is the **supported primary path**. Organization **SSO** (SAML via Proton for Business) uses the same Proton Core `LoginSsoActivity` as phone Android, but Horizon often breaks the **browser handoff** and **deep-link return**. Prefer email/password when the account has one; treat in-headset SSO as best-effort and plan on **PC assist** when it stalls.

Proton’s product guide: [How to use SSO with Proton](https://proton.me/support/sso) (Business / Enterprise + IdP such as Okta or Google).

## What works on Quest today

| Path | On Quest 3 |
| --- | --- |
| Email + password (`LoginTwoStepActivity` / `LoginActivity`) | Works — use the virtual keyboard or `./scripts/quest-enter-password.sh` |
| Sign in with SSO (`LoginSsoActivity`) | UI opens; IdP handoff / callback often needs PC assist |
| TV QR / session-fork | Not applicable to Drive Quest packaging — do not use |

Package under test: `me.proton.android.drive.quest` (legacy fallback `me.proton.android.drive`). Auth deep-link **scheme** is `protondrive` (`core_app_scheme` in upstream `config.xml`); the `.quest` suffix does not change it.

Verified on device (`adb` resolve):

```text
protondrive://account.proton.me/sso/login
  → me.proton.core.auth.presentation.ui.LoginSsoActivity
    (package me.proton.android.drive.quest)
```

Horizon also ships `com.oculus.browser` with `CustomTabsService` (`org.chromium.chrome.browser.customtabs.CustomTabsConnectionService`), so Core may open the IdP in a Custom Tab when the flag allows — otherwise it falls back to `ProtonWebViewActivity`.

## How Proton SSO handoff works (phone Android)

Upstream Proton Core (`LoginSsoActivity`):

1. User enters org email → app starts an SSO session against Proton’s API (`…/auth/sso/{token}`).
2. The app opens the IdP either in **Chrome Custom Tabs** (when enabled and a Custom Tabs provider exists) or in **`ProtonWebViewActivity`**.
3. Redirect base is `FinalRedirectBaseUrl=<scheme>://<api-host>` with `scheme` = `protondrive`.
4. After the IdP succeeds, the browser/WebView navigates to a custom URI such as:

   `protondrive://account.proton.me/sso/login` (plus login token / error fragment handled by Core).

5. `LoginSsoActivity` declares a `BROWSABLE` filter for `protondrive` + path `/sso/login` (`launchMode=singleInstance`) and finishes account setup when that intent arrives (`onNewIntent` for Custom Tabs).

## Horizon edge cases

### 1. Custom Tabs vs WebView

Quest 3 typically has **Oculus Browser** Custom Tabs. Core may still use the in-app WebView depending on feature flags. Either path can succeed if the IdP completes and hits the success URL regex (`login#token`). If the WebView/Custom Tab cannot load the IdP (TLS, “unsupported browser”, corporate Conditional Access), SSO stops here.

### 2. Deep-link return never reaches the app

After IdP success you may stay in Horizon Browser / a WebView panel while Proton Drive never resumes. Common causes:

- `protondrive://…/sso/login` is not delivered to `me.proton.android.drive.quest` (panel focus, browser swallows the custom scheme, or user closed the auth activity).
- Confusing `drive://proton.me/…` **Drive** deep links (browse/upload) with the **auth** `protondrive://…/sso/login` callback — different schemes.

Check from a PC with the headset connected:

```bash
# Who owns the SSO callback?
adb shell cmd package resolve-activity -a android.intent.action.VIEW \
  -d 'protondrive://account.proton.me/sso/login'

# Optional: watch for the callback while retrying SSO in the headset
adb logcat -d | grep -E 'LoginSso|sso/login|protondrive://|CustomTab|ProtonWebView' | tail -n 50
```

Automated probe (no account secrets):

```bash
./scripts/e2e-sso-horizon.sh
```

If resolve-activity does not point at Proton Drive Quest `LoginSsoActivity`, reinstall with `./scripts/install-quest.sh` and retry. Manually opening the library icon after a browser success **without** the token intent will not finish SSO.

### 3. IdP UX (2FA, device trust, approved browsers)

Many IdPs assume a phone or desktop: authenticator apps, push approve, hardware keys, or “managed browser only”. Horizon’s keyboard and browser panels make these painful or impossible. **PC assist** means:

1. Keep the Quest worn (or awake) so the Proton panel stays alive.
2. Use **Quest Link / casting** plus a real keyboard to complete the IdP screens shown in the headset WebView/Custom Tab, **or**
3. If the org IdP blocks Quest entirely, use email/password on Quest when policy allows a Proton password, or complete Drive login on a supported Android/desktop client for that account — this packaging cannot bypass IdP Conditional Access.

### 4. Wrong activity after “Sign in with SSO”

Expected: `me.proton.core.auth.presentation.ui.LoginSsoActivity` (email field + SSO continue). Patch `0001` keeps this activity landscape + `adjustResize` for the headset keyboard.

```bash
./scripts/e2e-quest.sh        # asserts MainActivity / AddAccount / Login*
./scripts/e2e-sso-horizon.sh  # asserts LoginSsoActivity owns protondrive://…/sso/login
```

## Recommended order for contributors / users

1. **Email/password** on Quest (documented in [usage.md](usage.md)) whenever the account has a Proton password.
2. Try **SSO in-headset** once; if the IdP page or callback fails, stop and use PC assist (Link/cast + keyboard) rather than retrying blindly.
3. Capture `resolve-activity` + logcat snippets above when filing a bug (see issue templates). Include `ANDROID_ADB_SERVER_PORT` if you used a non-default adb daemon.
4. Do not file SSO bugs against `drive://proton.me/upload/…` — that is the upload deeplink path ([share-intent-picker.md](share-intent-picker.md)), not auth.

## Out of scope

This project does not ship a custom SSO browser, rewrite Proton Core auth, or guarantee every corporate IdP on Horizon. Patches only ensure Quest opens phone email/SSO activities (`LoginSsoActivity` landscape + keyboard) instead of a broken TV/panel layout.
