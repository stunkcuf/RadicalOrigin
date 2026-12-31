# Director R26 — focus-interrupted movement (R110, Dec 31 07:00 Pacific)

State: **R110 isolated client source HOLD; 3255 live unchanged; R101 and cumulative R106 exact immutable HOLD; R108/R109 independent source HOLD.** [Director R26](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8254444620) · [Dev ACK](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8257649038) · [Art latest](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8256277196).

## Player outcome and observed defect

A brief interruption (e.g. switching windows) should never continue an old walk or orbit, even if a key-up is delayed or lost. The R106 trial focus-out handler released orbit capture and optional click-walk, but did not immediately cancel held manual movement. The exact compiled client was observed still moving on the existing authority when the genuine game-node focus notification was explicitly invoked but the fixture retained W. Classify as **reproduced input-event defect in the retained-key fixture; physical OS behavior INVESTIGATE**. This is not a player report of proven physical Alt-Tab malfunction.

The two-file client-only R110 patch reuses the existing movement-release guard and sends a zero movement intent immediately on focus loss, abandons captured orbit, click-walk and pending assisted combat, invalidates the prior HUD click, and prevents manual movement while a non-headless native window lacks focus. Old physical movement cannot resume until released; deliberate fresh W works. No authority, RPC, route, speed, collision, world/content, save schema, progression or reward change. No local or remote pause, disconnection or logout on focus loss. The click-walk/queued combat cancellation calls and actual non-headless focus predicate are source-reviewed only; the narrow executed acceptance is retained W/RMB capture and real acknowledged movement.

## Matched actual local TLS session (diagnostic, not real OS focus)

Exact Godot 4.8 stable Linux headless, 1024×576; original packed main scene, R106 native TLS authority, exact six unchanged graphics packs and embedded flow/bridge (cold/warm/corrupt repair). Held client is exact compiled R106; candidate overrides exactly two client source scripts without rebuilding R106. Separate matched rekeyed synthetic v17 after-Orin saves, no real player data. Normal cached Start Game/Enter, exact original hearth, real injected W and RMB events. Explicit synthetic `NOTIFICATION_WM_WINDOW_FOCUS_OUT` on the actual game node retained W in Godot's Input parser; no physical window focus manipulation.

| Observation | R106 compiled | R110 isolated source |
|---|---:|---:|
| Initial normal W, before RMB | 2.24 m | 2.24 m |
| RMB capture active before interruption, then released by handler | Yes | Yes |
| Immediate zero intent sent / movement guard set | No / no | Yes / yes |
| Travel from notification to .32 s settle sample | 1.68 m | 0.28 m |
| Further .65 s with W still held (acknowledged position difference) | **3.36 m** | **0.00 m** |
| Release W/RMB, fresh W facing back toward safe origin | 3.92 m | 3.64 m |
| Actual ESC Leave/Confirm, cached Start Game/Enter retained position error | 0 m | 0 m |
| HP, action sequence, story, commission, inventory and advancement | Unchanged | Unchanged |

Natural wall-clock sampling varies across local runs; not fixed-tick parity. No hidden action was sent (sequence 94 throughout). Both final durable profiles equal: story1025, commission1, ore0, Aether1, advancement[65,0,0,0], supplies[0,0,1]; HP156 observed. Two successful ordinary leave cycles, startup receipt and actual supervised durable transactions. The initial baseline reproduced drift but reached an edge and failed its fresh-forward restart; retain exact failed fixture/logs and corrected matched reverse-heading restart, not a claim the failure passed.

## Provenance and gate

[Exact source patch](dir-r26-focus-interruption.patch) applies/reverses with zero fuzz to exact R106 source; runtime 0aff24ab627d689e553aa2d1326c2b88acde81dbecac8d80096dc694ad275a2c → 81f56482da265af4e57ae2b8aec587f10fad37001fa572020eefda9122ea745f; game 767c103d7f2b6f887040f3a6ecb1708a999a8fa75a4286e3efa7bd70cb513a54 → 70f94ffadbe05464ce1091650530464dfe2126e1e795013288604cd5787b7336. [Machine observations and exact pins](dir-r26-focus-interruption.json) and [raw reproducible audit](dir-r26-focus-interruption-audit.tar.xz), archive SHA256 11c211d600cae2d76ce17737412dcb3dc5c8b92dc3041510211a43a8bd5c08d2. All R101/R106 four hashes and six graphics hashes match retained R109 inventory. No credential, private key, raw save ledger or actual player data in audit. No compiled export or staged artifact update.

Run start: actual public /health HTTP200 ready. Independently authenticated runtime build3255 ready, empty, no promotion intent at fresh 07:04:52.032 PT heartbeat; same existing active container and deployment, launcher channel exact 3255. Historical only, not authority to promote. No realm, channel, R2, branch structure, access, permissions, spend, schedules or portal changes; branch updated only for evidence and isolated source patch.

**HOLD / next:** physical approved Windows/GPU/WAN still unavailable here (no native display/GPU). No qualifying video and no still substitute. Physical Alt-Tab/focus-loss with real input, click-walk/queued action cancellation, correct fresh keys, clean full-motion and performance acceptance still required. This is not native visual or physical release evidence. R101 physical launcher/target motion/reconnect P0 remains above separate source corrections, no redundant R101 or full-route fixture iteration. Art: no new AABB or R18 asset loop; own-torso/arm/grip and normal-camera actual phase continuity INVESTIGATE, hardscape boundary unchanged. Keep exact existing art and world content, no new assets or remap. Follow latest Director priority and all release gates.
