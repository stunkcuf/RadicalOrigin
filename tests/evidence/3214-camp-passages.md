# Build 3214 — Camp-to-Camp Passages

## Player walkthrough

1. From the existing Windows launcher, Start Game and resume your own character. Trail expeditions remain optional; the original story and local camp jobs are unchanged.
2. At Lenswatch Camp, open J → Available and track **The Broken Sky-Reader**. Press Y at Sera to accept. Walk to Skybreak Lens and press Y to survey; personally contribute to the Windharp Howler kill; follow the route to Maro at Windward Camp and press Y to deliver.
3. At Maro, track **The Pilgrim’s Lantern**, survey Windharp Stones, defeat Ridgeback Rootguard, then deliver to Iven at Pilgrim’s Rest. At Iven, choose **The Northroad Promise**, survey Pilgrim’s Arch, defeat Hollow Howler, and deliver to Astra at Northroad Camp. No need to turn around to the original sender.
4. Friends may share the selected J plan using F2. Every hero accepts, surveys, contributes to combat and reports separately. All three deliveries award a total **12 Aether, 8 Dawnleaf, 7 Sunresin, 4 tonics and 660 XP** per hero, in addition to ordinary combat rewards. One camp job at a time, 30-minute session proof per route, 10-minute personal rest after delivery. Completed reward receipts survive reconnect; a realm restart can end unfinished session proof. Original local Y offers remain available and older clients retain their original packet.

## Exact QA — December 24 Pacific

- 189/189 focused checks on each of editable source, exact native PCK, and exact embedded Windows bridge mounted over the prior native baseline. Two consenting party members walked all nine route legs through collision-aware authority movement (15,040 ticks total), visited actual landmark sites, defeated actual simulated Windharp Howler, Ridgeback Rootguard and Hollow Howler in 60/57/75 combat ticks, and each independently delivered all three reports. Both heroes survived. Starting equipment and tonics were controlled fixtures, not new character progression claims. Actual named encounters were not bypassed. A separate first-hour regression starts a new isolated hero.
- Tests checked J row/selected action, F2 advisory matching, visible survey/target/receiver and local claim prompt, three personal route starts and end NPCs, wrong-order and remote reward denial, mixed old-client packet widths, capability gating, exact bounded action IDs, reconnect visibility of session proof, expiry, capacity, replay, independent reward and v17 cold persistence. Final failed-write proof uses a controlled ready job; write failure must not consume proof or edit the ledger.
- Regressions on each surface: 154 Camp Circuits, 120 Economy, 47 First Journey (9,019 authority ticks), 506 Three-Chapter Story Routes, 861 Field Triage Kit; 1,688 total. All exit zero. Native 3213 recovery and 3214 forward exact executable probes both opened isolated existing v17 ledger, acknowledged supervised checkpoint, completed real loopback TLS WebSocket upgrade and preserved ledger bytes. Native assertions were not assumed.
- Independently restored original retained 3128 archive plus 86 exact pinned source patches; 243 tracked GDScript files byte-compared. Exact 3213 native pack rebuilt from 77 readback chunks; pinned original Linux boot unchanged. 400/408 native resources preserved byte-for-byte; eight compiled scripts replaced. Existing six graphics-pack pins unchanged; no new visual assets, no substitution of missing editable originals.
- No graphical display/GPU in executor: no actual fresh rendered screenshot or screenshot Library entry. Tests verify authority and compiled data/bridge, not a physical Windows or WAN session. Windows hardware, independent two-home launch/reconnect, graphical performance, Steam readiness and measured MMO scale remain open.

## Recovery identity

- Source patch `ddd38682dd7308b6180a8a62d296a0bf673955f89dde0f0600362cd51a434791`; Git blob `7a83583685c6dd1628529fb1daea67e9ce7ff677`; source chain `tests/release3214/source-chain.json`.
- Archive SHA-256 `884937b85e7c04d8e978f855b7fef1d553550a4db729f3eddb893f2518996baa`.
- Native PCK 4,983,464 bytes SHA-256 `039084243004ff2bb3d1024ae482735c8f5f947d0cd1890906d26d88974e140d`; native tail 4,983,476 bytes SHA-256 `236a4f622bd3071f0b1e9296878cf324f82bc21dc53cddb20cd031d075077a1e`; native exe SHA-256 `165a263d86cf6431bdf3412f916737c49aaff30c94edd3bcdf2600970a3a0c3f`.
- Embedded flow 991,844 bytes SHA-256 `a881e4b275581781112f5c4d321efcd9148d3dc3b1b1027334e214710181488e`; bridge 1,000,540 bytes SHA-256 `c6e903fc76c76bd4cfdb2efcace6ef494556c62836b68e20e13e20a313508036`.

## Live promotion — Dec 24 Pacific

- Prior branch/channel 3213 and authenticated fresh ready/empty native heartbeat verified before exclusive target-specific intent. Immutable staging: 77 chunk readbacks, 14 exact committed Git blob readbacks, seven full Worker modules and eight inherited bindings; unchanged runtime handlers, compatibility, lease, cron, durable realm, private media and container configuration.
- Worker version `0b2913db-8202-4094-afab-691e67d65d01` deployed at 100% via `ce56761d-4752-452a-9a81-fe152072044e`. Initial container status briefly failed during startup; same running instance recovered within seconds. Fresh authenticated native 3214 ready/empty heartbeat verified after promotion (49 seconds old); independent public /health returned ready. Cleared only this run's exact marker and confirmed absent (heartbeat 55.6 seconds old at clearance).
- Existing channel advances with the matching exact client, source chain, native and evidence in the same fast-forward branch update; no alternate branch, no player interruption or intentional save wipe. Availability observations do not constitute physical Windows/WAN testing.
