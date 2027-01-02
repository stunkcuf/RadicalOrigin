# R152 — first Shade defeat, Waystation recovery and retry (Jan 2 01:00 Pacific)

**DIR-20270101-2251-R40** ([decision](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8301240615), [ACK](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8303311935)). R40 bounded Art dependencies closed/held; R101 real native first remains unavailable in this environment. Selected independent first-session contingency: what a new player experiences after losing the actual first encounter (not another terminal strike/rig or route-map investigation).

**Player outcome:** verified an actual defeat can be recovered without losing the preceding quest/commission and the player can return and win. Both stock versions incorrectly advertise combat controls at the empty recovery Waystation while a hostile objective is still tracked. Proposed a single reversible, presentation-only source correction. **ACCEPT as a bounded usability defect/candidate, HOLD for integration/native verification; not live, not a new numbered build.**

## Evidence — original compiled 3255 and frozen 3257

Exact existing bridge, respective embedded compiled flow, six existing full graphics packs, original PackedScene, actual isolated World, v17 synthetic ledger and actual TrialRuntime keyboard input/event path, snapshot encode/decode, HUD prompt and actor transform. Godot 4.8 stable, headless, 1024×576, scripted deterministic in-process steps; not video, real-time, native exported Windows execution, target GPU performance, TLS or two-home WAN. No existing player account/save used. Starting from a synthetic newly created PAX style 0, not the launcher or Awakening. No enemy/HP/position fabrication; movement walked the runtime's current guide with ordinary movement and E interaction.

| Milestone | Simulation tick | Observation (both exact stock builds) |
|---|---:|---|
| Steward Ilyra, 3 Lumenstone, Conduit Seal and delivery | 10–208 | Actual intro commission accepted, gathering and forge delivered; Ward HP150→156 |
| Lost Wayfarer and Tidekeeper Orin | 914–991 | Real progression reached story mask 1025 |
| First Shorebound Shade | 1040 | Living 148 HP, player 156 HP, within ordinary melee range |
| Remained in combat without attacking | 1057–1471 | Ten actual damage resolutions downed player to 0 HP |
| Downed | 1472 | Actual prompt “E   Recover at Waystation  •  or wait for a revive”; numerical actor tilt, not visual proof |
| Attempt movement, attack and dodge while downed | 1497 | Position and HP unchanged, ledger unchanged |
| E recovery | 1501 | Original Waystation (-4.5, 0, 13), 156/156, existing invulnerability; quest/commission/advancement/aether/supplies unchanged; no selectable living enemy; stock misleadingly still advertises combat |
| Replay recovery action sequence | 1502 | Denied; exact cold v17 state, no duplicate rewards |
| Walk back; fight once | 2057–2108 | Living first Shade re-engaged using ordinary 1/2 actions; first kill credit story mask 1033 durable, 140 HP; cold v17 exact |

Pre-/post-recovery durable values: story 1025, advancement [65,0,0,0], 1 aether, 1 commission, supplies [0,0,1], relic 0. Retry changes only the expected story milestone in the recorded subset. No mechanics, authority, recovery, terrain, reward or persistence changes requested.

## Exact correction — source-only HOLD

Root: `Journey.beacon_prompt` in `game/realm_journey.gd` unconditional hostile objective text. The branch already limits scope to first journey, stage zero, valid alive/non-fault/non-travel state, and existing runtime wrapper guard for rescue/explicit local story read. Proposed narrow change: use actual `Sim.Target.ordered` (same living 32 m Tab selection), keep combat text when selectable target exists, preserve normal actionable E cue if no target, otherwise “Approach the guardian • M map”. No new key, forced arrow, map or target functionality; no protocol, persistent schema, action or power changes. Existing 3257-source original recompiled separately as GDScript, compared to actual compiled wrapper; candidate source likewise compiled and invoked against the same actual frames and exact witness prompt, not injected into the real pack. Actual stock runtime continued driving the entire journey.

At recovery T1501/T1502, actual snapshot target list empty, original/source parity with compiled text “Tab target • Hold 1 Attack • 2 Skill • Shift dodge”; held source returns “Approach the guardian • M map.” Actual near living combat at T1040/T2057 and complete initial and retry path preserve original text; downed recovery and prior Ilyra/gather/forge/read and after-kill cue unchanged. Local actionable E preservation is source behavior; no separate native local-E replay claim. Candidate source patch applies and reverses on recovered 3257, checks exact SHA below. This is not an integrated candidate or pack build; next native acceptance must confirm local E/Tab selection threshold and explicit route-off, normal camera HUD readability and successful full down/recovery/retry without state change beyond intended kill. No source-only rendering claim.

## Reproduction and exact identities

- [Raw archive](dir-r40-first-shade-recovery.repro.tar.xz) includes scripts, original exact-chain pins and selective restoration procedure, baseline stock logs/JSON for both, side-by-side source run log/JSON, patch and summary. Source from original 3128 archive SHA256 `884937b85e7c04d8e978f855b7fef1d553550a4db729f3eddb893f2518996baa` and all 127 exact official ordered release patches verified via SHA256/Git blob, frozen 3256 and existing retained 3257 exact patch. No original source archive, private media, credentials, saves or player data in repro.
- 3255 Journey SHA256 `0bf7b12210e81b77a3439ae2f034ac6be3163402b5fed1d74c645ee4b3558fe7`; frozen 3257 Journey `9ee1942753761a3e632f0c573ed81f9e6aee49f3007df15f1c6577c8bdd31008`. Held corrected Journey `4489f775e9d41c9e806a37b3db67f413234f226ad453dfa3c460500ab05ff755`; [exact hold patch](dir-r40-first-shade-recovery.hold.patch) SHA256 `28252bcbbb17dddb00dd10712f23c079166c853a5ca4616f7731a5a8c0aa809a`.
- 3255 bridge SHA256 `5db07aa7f29eb74ad1e2715bc280e62a8308ce47a8fd257d6905d86d7872a2f9`, flow `e4e7db55bf48556ea5fd195e7cd2adc09d352d24a8bb4198a84b5857dc458643`; 3257 bridge `f5cfcbc8281faaa75393b16c4e04dfc13cb2ae454d0e917e63e8512c8046c795`, flow `07ad13747cb07001f57ef6ac76369958693d13141cdd59156fdc732af0e8548a`. Every pack pin in verifier. Archive reproduction expects prior R151/R04 retained originals and the exact original authorized Library source ZIP. Run from workspace with existing files, not via live realm.

## Live / staged / hold

Read initial branch bcf7f4a5cd234678c1fe910efa3fc34e084e28df and current channel build 3255, matching exact bridge bytes. Public /health HTTP 200 ready; independently authenticated private heartbeat 01:00:51.510 PT read 01:01:39.822 PT (48.312s) ready build 3255 empty at that observation; no intent HTTP404; unchanged original container and Worker. This is a point-in-time observation, not a continuing occupancy claim or permission to promote. No live or channel changes, new release artifacts, intent or service changes. R101 physical-native first pending; no compliant video in this environment (no display/physical GPU/authorized Windows/WAN). Art’s corridor and contact work remain closed/HOLD; no new asset dependency, no remap and no audio work. Next: physical R101 acceptance of frozen 3257 first, then reconsider exact held correction with fresh release gates; no change to schedule or release priority.
