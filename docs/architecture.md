# Architecture

Modeled on Proton Pass for Meta Quest and VoxHash `protonvpn-meta-quest`: phone `MainActivity` + core email/SSO auth activities.

```
Quest library / adb
        │
        ▼
┌───────────────────────────────┐
│ Proton Drive (patched)        │
│ MainActivity (phone)          │
│  └─ AddAccount / Login* / SSO │
│ Drive SDK + crypto            │
│  ├─ volumes / shares          │
│  ├─ list / download           │
│  └─ upload workers            │
│ → drive-api.proton.me         │
└───────────────────────────────┘
```

Quest patches:

1. `patches/0001-meta-quest-phone-email-auth.patch` — `com.oculus.supportedDevices`; landscape + `adjustResize` on MainActivity and core auth activities (including `LoginSsoActivity`).
2. `patches/0002-meta-quest-product-flavor.patch` — product flavor `quest` with `applicationIdSuffix = ".quest"`; Gradle target `assembleQuestDebug`.
3. `patches/0003-quest-unattended-upload-autostart.patch` — UploadTo autostart when deeplink presets parent folder; ProcessIntent presets My files for SEND and accepts cold-start `drive://` VIEW.
4. `patches/0004-quest-focus-menu.patch` — Quest nav-drawer **Focus** entry + `drive://proton.me/quest/focus` deeplink → Offline (downloaded media) with Horizon Focus hint. Meta Focus itself remains Horizon OS window chrome (More options → Focus); VPN Quest has no in-app Focus analogue.

Auth deep-link scheme remains `protondrive` (`core_app_scheme`); Drive content deep links use `drive://proton.me/…`. See [sso-horizon.md](sso-horizon.md) and [share-intent-picker.md](share-intent-picker.md).

Upstream crypto and Drive protocol remain inside the GPL Android sources — this repo does not reimplement SRP or OpenPGP.
