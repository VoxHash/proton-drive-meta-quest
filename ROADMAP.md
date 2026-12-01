# Roadmap

Unofficial Meta Quest packaging for Proton Drive Android (GPL). Keep milestones small and shippable.

## Done

- Phone / email login path on Quest 3 (Pass-style)
- `com.oculus.supportedDevices` + landscape auth activities
- Quest product flavor / `applicationIdSuffix` `.quest` (`me.proton.android.drive.quest`)
- Install + launch e2e (`e2e-quest.sh`) asserting Drive/auth UI
- Post-login e2e: authenticated browse + download evidence via `db-drive` / logcat (`e2e-postlogin.sh`)
- Unattended upload e2e via FileProvider `cache_tmp` + `drive://` VIEW deeplink (patch `0003`)
- Documentation kit (README, docs/, issue & PR templates, SECURITY/SUPPORT)
- GitHub Release with Quest debug APK asset (when built locally)
- SSO on Horizon docs — `protondrive://…/sso/login` deep-link / Custom Tabs / PC-assist edge cases (`docs/sso-horizon.md`, `scripts/e2e-sso-horizon.sh`)
- Share-intent / picker UX notes — FileProvider deeplink vs Horizon picker confirm (`docs/share-intent-picker.md`, `scripts/e2e-share-intent.sh`)
- Ops alignment with protonvpn-meta-quest — `ANDROID_ADB_SERVER_PORT` multi-adb hint in `quest-device.sh` / configuration / troubleshooting
- Removed in-app Focus menu (patch `0004`) — use upstream **Available offline**; Horizon Focus stays OS window chrome

## Next

1. **CI APK artifacts** — optional upload of Quest APK when CI runners can assemble `assembleQuestDebug` (needs JDK 17 + SDK + LFS/deps budget)
2. **F-Droid honesty** — note GPL sideload packaging is not an F-Droid listing (unless/until one exists)
3. **Community link** — Matrix/Discord only when a real channel exists (no placeholder invite)

## Out of scope (for now)

- Play Store / App Lab distribution
- Reimplementing Proton Drive crypto outside the GPL Android app
- Guaranteeing every corporate IdP Conditional Access policy inside Horizon Browser
- In-app Focus menu (Meta Focus is Horizon OS chrome; Offline remains the download surface)
