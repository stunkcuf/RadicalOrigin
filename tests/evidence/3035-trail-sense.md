# 0.30.35 approximate trail-sense evidence

Verified December 19, 2026 Pacific. Candidate only; not deployed.

## Player-visible change

- Nearby server-published salvage, active landmarks, independent materials, eligible commission veins and creatures produce one broad colored sector on the local radar and a short direction/distance-band card.
- The cue deliberately omits exact pins and metre counts. The physical object, terrain and optional detour remain the play. Gathered/depleted nodes disappear, full material pouches suppress their clue and personal earned salvage takes priority.
- This is client presentation over existing bounded area-of-interest data. It sends no action and changes no combat, reward, location, identity, progression or save schema.

## Verification

- `trail_sense_qa.gd`: personal salvage priority, gathering, full-pouch suppression, creature cues, eight-way direction and four distance bands passed without exact-distance output.
- `trail_sense_capture.gd`: fresh Nysa chose free exploration, walked normally from Waystation, received the approximate Sunresin clue, found and gathered it with E, exited and resumed the same identity and durable stock.
- `story_route_qa.gd`: fresh arrival, route selection, Tidewatch story dialogue, first fragment, inventory and clean exit passed.
- `wilderness_journey_qa.gd`, `trail_guidance_qa.gd` and `inventory_qa.gd`: habitat/resource density, shared reward/recall, bridge/trail routing, crafting, story and inventory persistence passed in isolated saves.

## Capture and release limits

- Exact Godot 4.8 game pack: `7,264,812` bytes, SHA-256 `68ff49bf0e7fde9dbb64b9601f1d4596d2e1bf63b1c6f383ed4ae0ed5a94cf08`. The pack's full self-test passed. The current launcher passed its corrupt/partial/offline/repair suite and a separate-process isolated HTTPS install/recheck without a redundant download.
- Fresh screenshot capture was attempted with both frame readback and Godot's movie writer. Frame readback cannot complete under this runner's headless display, and the dummy-renderer movie path exits inside Godot's texture readback. No earlier image is presented as new.
- A new Windows executable/ZIP could not be produced because the current runner has Godot 4.8 but does not have its Windows debug or release export templates. The tested game pack and source are preserved; this is not a native Windows build or a Library milestone.
- Native Windows execution, graphics/audio/performance, Steam verification and two-home reconnect remain unverified. No hosted promotion or live save write occurred. This private authoritative playtest is not evidence of MMO scale or Steam readiness.
