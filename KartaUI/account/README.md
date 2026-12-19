# Native KK Account

The tracked release uses https://kk.michaelswarm.site and @KKarta_app. It needs HTTPS POST support with TLS verification and redirects disabled. The browser link is copied if clipboard access is available. Otherwise select the displayed link or enter the comparison code on /pair. Direct sign-in is available on the production origin and also carries the Roblox identity hint, so the server can select or create the matching profile; a server without the hint keeps the older single-active-profile requirement. Use a trusted client only. The masked field cannot protect input against other scripts in the same process. Browser pairing remains available for profile selection and creation. Approve an existing active profile or name the first profile in that confirmation. A new active profile consumes one available seat.

When the Roblox `LocalPlayer` is available, both browser pairing and direct sign-in carry the Roblox user ID, username, display name and input class as a profile-selection hint. The website still requires the comparison code and explicit confirmation for browser pairing. It reuses a profile already linked to that Roblox ID, links a matching unbound legacy profile after confirmation, or creates a named profile within the license limit. The hint is not authentication. A connected device whose server response carries a different Roblox ID is rejected and its saved binding is cleared.

## Session lifetime

The native adapter remembers the device across Roblox processes. A supported host supplies cryptographically random bytes and private local file operations. The adapter splits the device grant with fresh random bytes; the pad file and the masked value file are both persistent and scoped to the universe and the Roblox player. Neither file alone permits sign-in. Both together are sensitive and assume a trusted host and trusted scripts; they do not protect against a compromised runtime. No password, full grant or either share is added to a config, report, queued script or teleport payload. A host without secure randomness or persistent storage cannot remember the device.

The server remains authoritative. A valid, active device grant is renewed for 30 days whenever the client checks it; the client removes the saved binding on logout, an explicit denial, or an expired/revoked device. Forgetting the device on the website therefore disconnects it on the next check. There is no local 12-hour cutoff. The client still requires the release to launch on the destination and rechecks the approved KK device before mounting. A transient network failure keeps the saved binding and retries with bounded backoff.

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
