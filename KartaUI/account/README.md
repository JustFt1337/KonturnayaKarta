# Native KK Account

The tracked release uses https://getkarta.store and @KKarta_app. It needs HTTPS POST support with TLS verification and redirects disabled. The browser link is copied if clipboard access is available. Otherwise select the displayed link or enter the comparison code on /pair. Direct sign-in is available on the production origin and also carries the Roblox identity hint, so the server can select or create the matching profile; a server without the hint keeps the older single-active-profile requirement. Use a trusted client only. The masked field cannot protect input against other scripts in the same process. Browser pairing remains available for profile selection and creation. Approve an existing active profile or name the first profile in that confirmation. A new active profile consumes one available seat.

When the Roblox `LocalPlayer` is available, both browser pairing and direct sign-in carry the Roblox user ID, username, display name and input class as a profile-selection hint. The website still requires the comparison code and explicit confirmation for browser pairing. It reuses a profile already linked to that Roblox ID, links a matching unbound legacy profile after confirmation, or creates a named profile within the license limit. The hint is not authentication. A connected device whose server response carries a different Roblox ID is rejected and its saved binding is cleared.

## Session lifetime

After the move to `https://getkarta.store`, pair the device again. The native adapter ignores unbound legacy grants and records from other origins. Only the exact production origin can use direct sign-in or the persistent rejoin vault. Custom builds still support browser pairing, and the offline preview uses simulated accounts.

The native adapter remembers the device across Roblox processes. A supported host supplies cryptographically random bytes and private local file operations. The adapter splits the device grant with fresh random bytes; the pad file and the masked value file are both persistent and scoped to the universe and the Roblox player. Neither file alone permits sign-in. Both together are sensitive and assume a trusted host and trusted scripts; they do not protect against a compromised runtime. No password, full grant or either share is added to a config, report, queued script or teleport payload. A host without secure randomness or persistent storage cannot remember the device.

The server remains authoritative. A valid, active device grant is renewed for 30 days whenever the client checks it; the client removes the saved binding on logout, an explicit denial, or an expired/revoked device. Forgetting the device on the website therefore disconnects it on the next check. There is no local 12-hour cutoff. The client still requires the release to launch on the destination and rechecks the approved KK device before mounting. A transient network failure keeps the saved binding and retries with bounded backoff.

Connection refreshes every 120 seconds. Entitlement operations check the session deadline and current grant. A transient failure pauses access until a successful check. Sign out clears local access first. Check Devices on the website if server revocation could not be confirmed. Existing gameplay has its own lifecycle.

## Reproduction

Run from the repository root with Luau and luau-web 1.5.1 installed.
In the Studio preview, set the KartaPreview LocalScript's `Theme` attribute
to `Festive` before Play. The Boolean attributes `ReducedMotion` and
`Performance` freeze and hide the decoration respectively. The workspace
uses the same settings on its first frame.

```sh
python3 KartaUI/build.py
python3 KartaUI/build_preview.py
python3 KartaUI/account/build.py candidate.luau --origin https://getkarta.store --bot KKarta_app
luau-compile --null release
node KartaUI/account/check.mjs
python3 KartaUI/account/build.py Preview.rbxlx --preview
```

The output path must be unused. Compare release with the candidate using LF normalization. Open Preview.rbxlx in Studio and use Play. Inspect=true holds Splash and Welcome until the Stage attribute changes. Test browser and code paths with Approve demo, Scenario=offline for connection failure, and the KK Account profile page after approval. Preview uses synthetic data. The live client shares the profile renderer, with additional device actions in Connection.

## W2 statistics

The tracked release opens locally on first use. Choose **Connect KK Account** on the Profile page to pair the device and enable **Stats** in that profile's data settings on the website. A saved binding is rechecked on launch. With Stats off, the client only rechecks permissions once a minute. Signed-out, offline and preview sessions never start statistics.

The independent sender reads permissions and capabilities before opening each session. A missing or explicitly unsupported capabilities route selects schema 1. Schema 2 requires a positive server response. History enables phase and buff observations. Inventory also needs History. System, stars, counters, extended buffs, petals and resource changes follow the server channel map. Resource changes report observed net differences over closed UTC minutes. Bag controls pollen, capacity, pollen changes and time with a full bag. Deploy KKartaBot fdf6680 or newer before enabling schema 2 stars so missing bag measurements can be omitted.

The sender samples every six seconds and on phase changes. Only the frame counter runs on Heartbeat. The sender queues up to 120 pending points in memory, sends one encoded request at a time and retries uncertain writes verbatim. It negotiates again on a revision change. Access loss or a sequence conflict stops the sender and drops its queue. After resolving the issue, use **Refresh connection** to check the binding and start a fresh negotiation. Normal shutdown attempts to flush and end the session while the runtime is still available.

Hiding KartaUI or disabling Dashboard leaves collection unchanged. Owner reports retain their separate diagnostic permissions and transport described in KartaCore/FarmingFoundation/AutomaticFarmReports.md.

### Verification

Run the Luau suites from the repository root. The HTTPS test additionally needs Node with luau-web 1.5.1, OpenSSL and a Python environment with KKartaBot's dependencies. Set KK_BOT_PATH if the matching backend checkout is outside ../KKartaBot. The test extracts the embedded adapters from release, simulates the game and clock, and starts the Python API on loopback with a temporary certificate and database.

```sh
luau tests/W2Delivery.luau tests/W2Readings.luau tests/W2Stars.luau tests/W2Snapshots.luau
python3 tests/w2_https.py
```

The tracked release uses CRLF. Native font metrics, clipboard integration, transfer behavior, live game signals and rendering require a game host.

## Loader modules

`Crypto.luau`, `AntiTamper.luau`, `Loader.luau` and `LoaderFlow.luau` are embedded into `stage1_loader.luau` by `tools/build_pipeline/build_stages.py`; they are not part of the single-script `release`. `Device.loader` keeps the device bearer private and selects only `loader/challenge`, `loader/payload` and `loader/report`. The loader uses pure Luau SHA-256, HMAC-SHA256, Base64, hex and RFC 8439 ChaCha20. Level 1 (`loadstring_lclosure`) stops Stage 2; levels 2 and 3 are reported without blocking.

```sh
luau tests/LoaderCrypto.luau tests/AntiTamper.luau tests/LoaderProtocol.luau tests/LoaderFlow.luau
python tools/build_pipeline/build_stages.py --check
```
