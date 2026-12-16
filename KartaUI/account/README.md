# KK Account · A5 review build

Run from the root of KonturnayaKarta with Python 3.12. Choose an unused output path.

```sh
python3 KartaUI/account/build.py release-account.luau
npm install --ignore-scripts --no-save --no-package-lock luau-web@1.5.1
node KartaUI/account/check.mjs
```

This opt-in functional prototype leaves the shipped release and local settings format unchanged. The builder relocates the single embedded KartaUI 2.0 bundle before initialization, inserts the device screen, adds a Bridge tab before Mount and hands off to the existing reveal animation after K.appearance. Each insertion requires exactly one match. No external scripts are downloaded. The review build targets the proposed origin https://kk.michaelswarm.site. **Do not distribute or use with personal data before origin approval, TLS and backend validation.**

## Host contract

Use only a permitted host with player UI and HTTPS enabled. The optional first argument is a table with synchronous functions (these may yield).

- `request(options)` must enforce certificate verification, reject redirects and return StatusCode and Body without logging headers or bodies. The default uses the same host HTTP capability as release, without its response logger. There is no network workaround if the host lacks this capability.
- `open(url)` or `copy(url)` should return false on failure. Only hardcoded account pages and the bot are offered. The link stays selectable on screen. Telegram opens the bot's cabinet. Compare the code on the website after signing in there.
- Optional `vault = {read, save, clear}` with host-protected storage, immediate atomic operations, dedicated to this origin. Memory only by default. Never supply profile file I/O. Any device bearer in an untrusted host can be stolen. Revoke remotely when in doubt.
- `reducedMotion=true` suppresses splash tweens. Existing preferences control the main workspace.

## Review checklist

1. Inspect at phone portrait, landscape and desktop sizes. Confirm the centered Amethyst card, BuilderSans type, keyboard focus, readable code and no overlapping windows.
2. Start with no vault. Request a code, press repeatedly, cancel during polling and simulate a late successful response. Only the current attempt may open the workspace. Try a disconnected host, 429, expiry and denial.
3. Approve an isolated synthetic profile. Confirm the greeting and local settings, refresh the account tab, renew the license, then revoke this device from the site. Check access again and restart.
4. Sign out while offline. Verify the warning and confirm server revocation separately. Signing out disconnects KK services. It does not unload the local application.

CI compiles the generated Luau bundle and exercises device logic with a fake transport. It does not run gameplay, the Roblox renderer, or a production service. Native visual review and recording are outstanding. The client text is English. Avatars use initials unless a native asset is provided. Cancel applies before admission. A stalled legacy startup after admission allows dismissal after 30 seconds and removes the overlay at 90 seconds, without interrupting gameplay code.
