# 0.30.37 authoritative cover evidence

Verified December 19, 2026 Pacific. Client/authority candidate only; hosted authority unchanged.

## Player-visible change

- Trial pillars, Heartwood Frontier trees and Tideglass Reservoir columns now block targeted attacks as well as movement. A player can break an enemy's line by using the world instead of fighting through scenery.
- When a selected creature is close enough but an obstacle crosses the attack segment, the target card reads `Line blocked` on a matching 3037+ authority. Range and cover remain separate, readable conditions. The client deliberately withholds this state from the older hosted authority, whose combat rules predate cover.
- The server authority performs the compact XZ segment test against the same obstacle positions and radii used by movement. A client never claims line of sight, damage or a cooldown.

## Verification

- `targeted_combat_qa.gd`: clear and blocked segments, trial pillar, frontier tree and reservoir column cover passed. Exact-target identity, cooldown, range, encounter leash, stale target, replay rejection, legacy nearest targeting and protected camps also passed.
- `targeting_capture.gd`: a fresh isolated traveler entered a local realm, received a natural ambient creature, selected it with Tab and direct click, proved range rejection, walked normally into range, dealt authority-confirmed damage from 254 to 229 HP and cleared the target.
- `combat_pacing_qa.gd`: Mage, Rogue, Warrior and Cleric basics/signatures across three hunts passed with fresh and level-four geared profiles.
- `story_route_qa.gd`, `wilderness_journey_qa.gd`, `inventory_qa.gd` and `trail_sense_qa.gd`: arrival/story travel, wilderness density/rewards, crafting and private persistence, and approximate discovery passed in separate isolated data roots.
- Exact Godot 4.8 game pack: `7,267,420` bytes, SHA-256 `226b505b58a7b73bbabfe1563154b5e9fe2414f8a0cae3b5677108cd61c34094`. Complete exported-data self-test passed. The launcher passed malformed/corrupt/partial refusal, cache repair and offline launch. A separate-process isolated HTTPS run installed build 3037 and rechecked without downloading again.

## Limits

- The line test covers the collision-authored pillar/tree/column sets. It is not yet a general terrain occlusion or vertical ray system; cliffs and every decorative prop are not claimed as cover.
- Fresh capture was attempted from the exact pack, but this execution host exposes Godot's dummy headless display. Frame readback did not complete before the bounded 25-second stop and produced no image. No prior image is reused.
- Godot 4.8 is installed, but this runner lacks its Windows debug and release export templates. The exact game data and updater path are verified on Linux, but no new executable/ZIP or Library build was produced and native Windows behavior is unverified.
- Hosted promotion, a fresh hosted readiness check, native Windows/Steam verification and documented two-home reconnect remain pending. No live cloud setting, server, hero or billing resource changed in this run.
