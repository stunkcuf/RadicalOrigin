# 0.30.61 — trail dispatches

Two optional solo or parallel courier routes, **Sunvale Dispatch** and
**Bellroad Dispatch**, use original roadside courier, relay and receiver
posts placed along the existing physical trade roads. Explore near a courier
to reveal its D marker and E prompt. Accept a dispatch, follow the current
wayfinder target to stamp it, then deliver it within three minutes. Each
completed route earns one Aether and up to 25 XP, matching the existing
ordinary hunt reward. No commission, combat, new level gate or teleport.
Personal route state and a three-minute per-route cooldown remain transient;
the committed reward is durable. Death, travel, recall, timeout or disconnect
clears unfinished cargo; no new saved field or inventory item. The oldest
clients and older authorities see normal exploration only. Markers are shown
only for nearby courier boards and the player's accepted next checkpoint.

## Verification

- Source and exact Windows-format pack tested both routes, all six terrain
  and interaction points, original marker nodes, actual E action path,
  distinct player state, correct next waypoint, ordered pickup/stamp/delivery,
  duplicate/remote/legacy/travel/expired rejection, exact cooldown, failed
  durable transaction, death/transfer cancellation, strict private packet,
  no base snapshot schema change, exact cold reward.
- Actual mixed two-client TLS exercise: Rook on 3060 walked to the new
  courier and did not see or acquire an invisible task. Aster on 3061 walked
  from the plaza to the Sunvale courier, stamped at the relay and delivered at
  the receiver with actual keyboard input and live server-confirmed directions.
  Exactly one Aether and 25 XP earned and no duplicate delivery reward.
- Exact old-to-new native client/store transition, cold restart and rollback/
  forward tests verify retained gear, profile balances, exploration and new
  material earned during recovery. Prior 3060 recovery client had a nonfatal two-object exit warning. Bellroad used the local actual simulation
  and terrain checks rather than a second live-walking session.
- Full exact game self-test, matched loadouts, existing signal shelters, dodge
  counterplay, equipment screen, trail waymarks, prior launcher update integrity
  and two compatible Worker fixtures passed.
- Exact 3061 and 3060 native parts verified privately (11 each) and identical
  Worker runtime, bindings and handlers; candidate version 44 staged, not live
  until verified empty-realm promotion and matched Windows channel.
- No graphical display or native Windows device available in this runner;
  actual model nodes, real UI guidance/keyboard input and headless rendering
  were checked. Screenshots and physical Windows/Steam tests remain outstanding.

## Publication

Worker 44 3b20c11a-613b-4ab5-9a07-d1ff955a7137 deployed at
2026-12-20T04:03:49.766344Z after fresh ready/empty 3060 observation at
04:02:52.336. Existing named instance restarted 04:03:53.510, reported
native 3061 ready 04:04:00.003; public health HTTP 200 ready. Two private
checkpoint archives confirmed. Target-only promotion authorization closed
04:04:14.719. Matching Windows feed after native readiness. Exact prior
3060 Worker 43 remains compatible recovery. No new infrastructure, billing,
binding, secrets or lifecycle changes.
