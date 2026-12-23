# Build 3165 — First Journey and weapon presentation

## Changes
- The Broken Beacon now presents one named contact/guardian/turn-in at a time, purpose, acknowledged evidence/shade progress, current action and collision-aware direction in a persistent 132px quest card. Early contacts get precise guidance without revealing later undiscovered settlements. T restores First Journey; J displays the current task. E/number/Enter reward and forge inputs, Tab/attack/skill/sustain/Shift dodge are the actual bound controls. Story receipt messages follow accepted deltas; cold snapshots do not replay them. Combined the unique independent first-beacon handoff (commit 2ad30ef) into this version.
- First relic and second settlement steps now explain why, cost/effect and next action. Existing story flags and rewards untouched, no new save field/RPC.
- Actual Vanguard, Astral Focus, Veilblade and Dawn Censer imported meshes gain compact Duelist and larger Channeler geometry above the unchanged handle; original topology/materials kept. Cached geometry uses transformed normals and tangents. No additional art download. Acknowledged choice changes basic/signature/alternate visual timing and motion. Subtle ready stance, class sustain and evade poses now differ; same exact sockets and rigs, no damage or cooldown changes. Other existing art packs and intro audio retain their prior hash pins.

## Exact tests
- Fresh hero via normal authoritative movement, 3 pieces of evidence, 4 Shade kills, personal reward, actual relic, walked to second settlement, cold reopen: 47/47 checks, 9,019 ticks in source, exact native and exact bridge overlay.
- Four imported class weapons, original grip dimensions and mesh topology/materials, variant geometry and pose fingerprints: 279/279 each on source, native and bridge using actual available UX13 rig, all four jobs, three choices and five actions. One of five actual rig files locally available. Does not prove remaining rigs or rendered appearance.
- Combat focus input/target/damage-related behavior regression 50/50 native and exact bridge.
- 401/408 native asset/resource entries byte-identical to 3164, seven updated scripts. Source patch reapplied to recovered 3164; nine changed/new source files byte-identical.
- Reconstructed executable opened the existing v17 isolated fixture, checkpoint supervisor ready, local TLS WebSocket upgrade succeeded with unchanged ledger bytes.
- 74/74 immutable private R2 parts uploaded and read back byte-identical.
- No actual Windows/GPU running-game screenshot: environment does not permit working X sockets; four rig raw assets absent locally. Rendering/rig clipping/visual quality and newcomer user acceptance remain open. This is a first polish iteration, not finished character art. No forced active-session restart.

## Deployment
Worker version 1a7415c7-1022-4ef6-a7b8-bb2f7f65341b; guarded empty-realm promotion at December 22, 2026 19:12 Pacific. Exact target private heartbeat reported build 3165 ready, unoccupied. Public /health returned ready, HTTP 200. Launcher channel and embedded flow advanced in this same direct branch commit.
