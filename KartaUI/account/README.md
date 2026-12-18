# Native KK Account

The tracked release uses https://kk.michaelswarm.site and @KKarta_app. It needs HTTPS POST support with TLS verification and redirects disabled. The browser link is copied if clipboard access is available. Otherwise select the displayed link or enter the comparison code on /pair. Enter the password only on the website. The W2.1.1 server proposes a profile by Roblox ID within the current account. Compare the code and confirm the displayed account, game profile and input class. Legacy unbound names require confirmation before linking. A new active profile consumes one available seat.

## W2.1.1 host contract

Use with JustFt1337/KKartaBot#12. The browser fragment carries only the comparison code. A signed-in browser or a fresh password check can obtain a one-use decision ticket. Auto-selection requires the new backend. Device Code remains available through /pair. No player ID or platform hint authenticates a user.

For controlled builds, pass host.open(httpsUrl) and host.vault only from a trusted integration. An opener returns false or throws on failure. The vault must isolate the caller and user in protected storage, read(scope) returns a string or nil, save(value,scope) and clear(scope) must support read-back. Scope includes the exact HTTPS origin and Roblox ID. Never expose the adapter or grant through a shared environment. A changed Roblox ID cannot reuse a saved credential. The server checks the account, token, active profile and license on resume. Grants last at most 30 days. A new approval on the same profile and input class rotates the prior grant. This is a logical connection, not physical device recognition.

## Session lifetime

The release supplies no persistent vault. Respawn retains the existing ScreenGui and controller. A new execution environment after teleport, server hop or auto rejoin requires approval again. No grant is put into queued code, teleport data or KartaConfig. A failed transfer in the same environment keeps the session. A second launch while the mounted workspace exists returns early.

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

The frozen accountConnection adapter retains named access checks and statistics preferences. The internal Device module retains the permission-checked transport interface for future integration. The release does not install collectors, uploads, lab tools or overview observers. Test those separately in #54 with the corresponding server and consent. The matching server HTTPS harness is in KKartaBot WebsiteW1/device.mjs. Use a disposable database.

Native font metrics, clipboard integration, transfer behavior and rendering require a game host.
