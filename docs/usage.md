# Usage

1. Launch Proton Drive from the Quest library (or `./scripts/launch-quest.sh`).
2. Sign in with Proton email/password (SRP). Complete 2FA on-device if prompted.
3. Organization SSO: use **Sign in with SSO** only when required — see [sso-horizon.md](sso-horizon.md). Prefer email/password when the account has a Proton password; plan PC assist (Quest Link/cast + keyboard) if the IdP stalls.
4. Browse My files / shares.
5. Open or download files in the headset UI.
6. **Focus (Quest):** open the nav drawer → **Focus** (or `drive://proton.me/quest/focus`) to jump to Offline / downloaded files and see the Horizon Focus hint. To enlarge the panel, use Horizon’s window **More options → Focus** (OS chrome; not an in-app Intent). Probe with `./scripts/e2e-focus.sh`.
7. Uploads: use the app’s share/picker flows where Horizon allows (manual confirm), or run `./scripts/e2e-postlogin.sh` / `./scripts/e2e-share-intent.sh` after login for an unattended FileProvider + `drive://` upload probe — see [share-intent-picker.md](share-intent-picker.md).
8. If password symbols fail, focus the password field and run `PROTON_PASSWORD='…' ./scripts/quest-enter-password.sh`.
