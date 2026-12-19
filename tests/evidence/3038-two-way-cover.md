# 0.30.38 two-way combat-cover evidence

Verified December 19, 2026 Pacific. Client/authority candidate only; hosted authority unchanged.

## Player-visible change

- Collision-authored trial pillars, Heartwood Frontier trees and Tideglass Reservoir columns now protect players from enemy targeted casts as well as blocking player attacks.
- A blocked enemy does not begin a cast through the obstacle. It keeps using the existing server-owned movement and collision steering to close or flank until sight is clear.
- The authority rechecks the line when a warned cast resolves. Reaching cover during the warning prevents the hit; clear sight retains the normal telegraph, cooldown and damage.

## Verification

- `targeted_combat_qa.gd`: a ranged enemy behind a trial pillar did not cast, advanced instead, failed to damage a player who reached cover during a pending beam, then started a normal cast after sight became clear. Player-to-enemy pillar/tree/column blocking, exact target, cooldown, range, stale target, replay rejection and protected camps also passed.
- `cover_capture.gd`: fresh Veyra entered a local realm, and a real authority snapshot placed a Rootguard across a collision-matched Waystation pillar. Selection resolved to `Line blocked`, then the session exited cleanly. The staged actor makes the presentation deterministic; it does not bypass the live snapshot, target or authority line checks.
- `combat_pacing_qa.gd`, `frontier_camps_qa.gd`, `dodge_route_qa.gd` and `wild_hunts_qa.gd`: all four classes across three hunts, public frontier, reservoir dodge/warning cleanup, eight simultaneous hunts, contribution/reward, cooldown and elite bypass passed in isolated homes.
- `story_route_qa.gd`, `wilderness_journey_qa.gd`, `inventory_qa.gd`, `trail_sense_qa.gd` and `release_announcement_qa.gd`: arrival/story travel, wilderness density/rewards, crafting and private persistence, approximate discovery, version reset/readvertisement and reconnect behavior passed in separate isolated data roots.
- Exact Godot 4.8 game pack: `7,267,916` bytes, SHA-256 `33ffb54b5d8abb2a60f7d31b6ee9ae3f615115b3a0709104e7b47de544256eb6`. Complete exported-data self-test passed. The launcher passed malformed/corrupt/partial refusal, cache repair and offline launch. A separate-process isolated HTTPS run installed build 3038 and rechecked without downloading again.

## Limits

- Cover is limited to the collision-authored pillar/tree/column sets. Terrain ridges, cliffs and every decorative prop are not yet claimed as authoritative occluders.
- A fresh exact-pack capture was attempted from the Veyra/Rootguard cover scene, but this execution host exposes only Godot's dummy headless display. Frame readback did not complete before the bounded 25-second stop and produced no image. No prior image is reused.
- Godot 4.8 is installed, but this runner lacks its Windows debug and release export templates. The exact game data and updater are verified on Linux; no new executable/ZIP or Library build was produced and native Windows behavior is unverified.
- Hosted authority remains 3019 at the last observation. Hosted promotion, fresh readiness, native Windows/Steam verification and documented two-home reconnect remain pending. No live cloud setting, server, hero or billing resource changed in this run.
