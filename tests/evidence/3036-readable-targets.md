# 0.30.36 readable creature-target evidence

Verified December 19, 2026 Pacific. Client candidate only; hosted authority unchanged.

## Player-visible change

- Up to six close visible creatures display their actual species name, current health, broad `Standard` / `Formidable` / `Elite` threat and rounded distance above the model. The selected creature is gold and kept first.
- Click or Tab selects. A deliberate double-click requests the basic attack while 1 and 2 remain the normal hotbar controls.
- Double-click uses the existing encoded target intent. The authority still verifies exact target identity, life, distance, encounter leash, action sequence and cooldown before damage. No auto-run, client damage, save field, reward, spawn or packet-layout change.

## Verification

- `targeted_combat_qa.gd`: nameplate distance boundary, selected-target priority, stable name/threat output, target codec limits, deterministic cycling, exact selected foe, cooldown, range, stale target, replay rejection, legacy fallback and protected encounter camps passed.
- `targeting_capture.gd`: a fresh isolated traveler entered a local realm, received a natural ambient creature, selected it with Tab and direct click, proved an out-of-range attack caused no damage, walked normally into range, double-clicked the creature for authority-confirmed damage and cleared the lock.
- `story_route_qa.gd`, `wilderness_journey_qa.gd`, `inventory_qa.gd`, `trail_sense_qa.gd` and `combat_pacing_qa.gd`: arrival/story, terrain-checked world density, rewards/recall, crafting/persistence, approximate discovery and all four classes across three hunts passed in isolated data roots.
- Exact Godot 4.8 game pack: `7,266,012` bytes, SHA-256 `96a62f48ed7c2c9116f5ff095b74bb3d6fe4a443fd3d946639c9a368a82374ef`. The complete exported-pack self-test passed. The current launcher passed corrupt/partial/malformed update refusal, digest/cache repair and offline launch; a separate-process isolated HTTPS test installed 3036 and rechecked without downloading it again.

## Limits

- Threat bands are encounter-strength descriptions because the realm protocol does not yet publish enemy experience levels. No fake level number is shown.
- Fresh capture was attempted with the actual targeting journey, but this execution host exposes only Godot's dummy headless display driver. Frame readback did not complete before the bounded 25-second stop and produced no image. No earlier screenshot is presented as new.
- Godot 4.8 is installed, but its Windows debug/release export templates are missing from this runner, so a new executable/ZIP could not be produced. Existing invited launchers can still auto-patch; that path is verified on Linux, not native Windows.
- Native Windows input/rendering, Steam verification, hosted promotion and two-home reconnect remain unverified.
