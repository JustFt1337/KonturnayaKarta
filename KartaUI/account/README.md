# Native KK Account

The tracked release uses https://kk.michaelswarm.site and @KKarta_app. It needs HTTPS POST support with TLS verification and redirects disabled. The browser link is copied if clipboard access is available. Otherwise select the displayed link or enter the comparison code on /pair. Direct sign-in is available for a single active profile on the production origin. Use a trusted client only. The masked field cannot protect input against other scripts in the same process. Browser pairing remains available for profile selection and creation. Approve an existing active profile or name the first profile in that confirmation. A new active profile consumes one available seat.

## Session lifetime

The native adapter offers **Rejoin · 12h since last sync** for the current Roblox process and the same universe and player. A supported host supplies cryptographically random bytes, private local file operations and working client teleport settings. The adapter splits the device grant with fresh random bytes. The local file holds the random pad, the transient client setting holds the masked value. Neither share alone permits sign-in. Both stores together are sensitive. This assumes a trusted host and scripts. It does not protect against a compromised runtime. No password, full grant or share is added to a config, report, queued script or teleport payload. Closing Roblox loses the transient share. Orphan pad files from a closed process are unusable alone.

The client still requires the release to launch on the destination. It rechecks the approved KK device with the issuing HTTPS origin before mounting. Temporary failures retry with bounded backoff. Logout, invalid credentials and local expiry clear the binding. Verified reconnects and successful periodic checks refresh the local 12-hour window. The server renews a valid grant for 30 days on use. Session only means manual approval is needed after a transfer. In particular, a host with no secure randomness or no storage must not fall back to writing a bearer to disk. A manually closed or disconnected client may need the first sign-in again.

Connection refreshes every 120 seconds. Entitlement operations check the session deadline and current grant. A transient failure pauses access until a successful check. Sign out clears local access first. Check Devices on the website if server revocation could not be confirmed. Existing gameplay has its own lifecycle.

## Reproduction

Run from the repository root with Luau and luau-web 1.5.1 installed.

```sh
python3 KartaUI/build.py
python3 KartaUI/account/build.py candidate.luau --origin https://kk.michaelswarm.site --bot KKarta_app
luau-compile --null release
node KartaUI/account/check.mjs
python3 KartaUI/account/build.py Preview.rbxlx --preview
```

The output path must be unused. Compare release with the candidate using LF normalization. Open Preview.rbxlx in Studio and use Play. Inspect=true holds Splash and Welcome until the Stage attribute changes. Test browser and code paths with Approve demo, Scenario=offline for connection failure, and the KK Account profile page after approval. Preview uses synthetic data. The live client shares the profile renderer, with additional device actions in Connection.

## W2.4.2

The frozen accountConnection adapter retains named access checks and statistics preferences. The internal Device module retains the permission-checked transport interface for future integration. Owner diagnostics use the profile-scoped adapter documented in KartaCore/FarmingFoundation/AutomaticFarmReports.md. Other accounts do not start automatic owner reports. The matching server HTTPS harness is in KKartaBot WebsiteW1/device.mjs. Use a disposable database.

Native font metrics, clipboard integration, transfer behavior and rendering require a game host.
