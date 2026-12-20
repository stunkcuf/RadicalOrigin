# 0.30.60 — matched crafted equipment

Open I or B, then **Loadout sets**, to inspect four chest/main-hand pairings.
The catalog shows which pieces are owned, which are fitted as an active set,
remaining total Aether and Sunresin, actual current/projected cooldown or
protection, and separate chest and weapon actions. Use a forge to craft missing
pieces; owned gear can be changed free when safely out of combat. Each existing
item retains its own stats and ownership. Two commissions unlock the weapon tier.
There is no new item, saved field, transaction, RPC, currency or gear mask.

| Chest | Weapon | Matched set | Extra effect |
|---|---|---|---|
| Sunward Vest | Duelist | Sunward Vanguard | 6% less incoming after armor; 20.1% reduction overall |
| Sunward Vest | Channeler | Sunward Renewal | 12% shorter skill 3 cooldown; tonic's own recovery unchanged |
| Stormthread Mantle | Duelist | Stormthread Pursuit | 10% shorter dodge cooldown, protection and distance unchanged |
| Stormthread Mantle | Channeler | Stormthread Conduit | 10% shorter shared skill 2/6 cooldown, damage unchanged |

Server derives the active set from accepted, valid v14 ownership, selected chest
and weapon, and per-connection capability. The set is not saved or earned
separately; a swap does not reset an in-progress cooldown. Multipliers stack with
the respective existing gear/mastery benefits. The bounded same-zone roster
announces only active rank; old clients and old authorities retain base gear
behavior. A small torso-attached emblem follows acknowledged world and inventory
avatars. It is distinct from optional earned-cosmetic badges.

## Actual verification

- Source + exact Windows-format pack: zero errors across four classes, four sets,
  compatible/non-compatible authority state, damage, signature/sustain/dodge
  timers and actual tonic recovery. Strict packet validation, material need,
  layout bounds, and all 20 race/class crest attachments/reversions.
- Exact pack: gameplay self-test, weapon choice (72 combat comparisons), armor,
  earned armguard, dodge counter, class sustain and equipment screens passed.
- Real two-player TLS with exact prior and new Windows-format packs and native
  Linux authorities: prior 3059 -> upgrade 3060 -> cold 3060 -> 3059 recovery ->
  forward 3060. Aster used actual bag set cards and buttons to forge Stormthread
  Mantle and Duelist for 6 Aether and 5 Sunresin; accepted gear and both actual
  crest nodes appeared. New Aster's Shift timer measured 1.620s; prior Rook's
  measured 1.800s. Exact v14 profiles, balances and map bits survived all
  transitions, including resin earned during prior recovery. A first QA route
  from workshop intersected a structure; reroute via plaza passed. Prior 3059
  recovery client emitted a nonfatal two-object warning on exit.
- Prior launcher installed the exact 3060 pack and rejected malformed,
  unauthorized, partial and corrupt downloads; repaired the cache and launched
  offline. Both Worker fixtures passed idle checkpoint gating and recovery.
- Exact private native chunks for 3060 and 3059 (11 each) read back byte-for-byte.
  Verified candidate Worker 43 modules, runtime, handlers and bindings match
  prepared release and prior runtime. Earlier staged Worker 42 lacked export
  metadata and was **never deployed**; 43 restores exact runtime metadata.
- No display server or external Windows device for actual screenshots or native
  Windows execution. Headless real UI input and model nodes tested; visual polish,
  physical Windows devices, Steam and capacity verification remain open.

## Publication

Worker 43, f89a1559-9fe5-466a-9310-8002adddf4e5, deployed 2026-12-20
03:47:34.494163 UTC after fresh ready/empty 3059 observation at
03:46:51.669. The existing named instance restarted at 03:47:52.933, reported
native 3060 ready at 03:47:58.443, and public health returned HTTP 200 ready.
Two private checkpoint archives were confirmed. Target-specific promotion
intent closed at 03:48:16.768. Matching Windows launcher feed published after
native readiness; the exact prior 3059 Worker 41 remains available for recovery.
No new infrastructure, secret, billing or idle lifecycle changes.
