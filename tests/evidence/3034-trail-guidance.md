# 0.30.34 trail-aware journey evidence

Verified December 19, 2026 Pacific. Candidate only; not deployed.

## Player-visible change

- Long non-hostile objectives point to one real trade-road junction at a time; the objective card keeps the final destination and bearing.
- Local radar and the world marker use that next turn, so an adventure follows authored roads and bridge links instead of a straight line through rivers or empty country.
- Nearby interactions and moving hostile targets remain exact. Explore Freely still hides guidance. No movement, fog reveal, reward, identity or save mutation is added.

## Verification

- `trail_guidance_qa.gd`: distant destination resolved to a forward point on the authored road, final destination retained, nearby and hostile targets left exact.
- `story_route_qa.gd`: fresh Aelia arrival received a trail junction, selected free exploration, re-tracked the story without a combat request, walked to Tidewatch, spoke to the guide, recovered the first fragment, inspected inventory and exited cleanly.
- `wilderness_journey_qa.gd`: 22 terrain-checked habitats and 22 commission veins, shared reward/recall, durable map and unchanged progression passed.
- `bridge_routes_qa.gd`: 1.1 km alternate route, 1,112 dry samples, 300 elevated wet samples, minimum 3.33 m clearance, protected current and authoritative movement both directions passed.
- `regional_chart_qa.gd` and `inventory_qa.gd`: fog/cache/landmark chart rules and crafting/story/inventory persistence passed.
- Exact exported Windows game data passed the complete `--self-test` suite. The current launcher passed corrupt/partial/malformed update rejection, install, digest verification, cached repair, offline launch and no-redownload checks. A separate local HTTPS process installed build 3034 and the next process reported it up to date.

## Candidate artifacts

- Windows x64 player ZIP: `RadicalOrigins-0.30.34-Eldryth-Windows-x64.zip`, 45,052,648 bytes, SHA-256 `23c660f740f85990765bf9cabe3a266a2ae46f7ac59e56806dbd2c18e38e0f29`; archive integrity passed and the root-level launcher flow is retained.
- Launcher executable: 104,553,512 bytes, SHA-256 `4d91571408bb577f9cb42a4a61b53500fcc69175e7e645a32e34852d3f47fe1f`.
- Game pack: 7,260,888 bytes, SHA-256 `738f4157d130832a698525bca663f825524197e8baee884876c1ffe521d2018d`.
- The player ZIP is preserved in the project Library. This is a cross-built Windows candidate; it was verified as exported game data on Linux, not executed natively on Windows.

## Capture and release limits

- Fresh in-game capture is blocked in this run: the managed workspace denied both Unix and TCP display sockets; Godot's headless frame readback hung and was stopped. No old screenshot is presented as new.
- Native Windows execution, graphics/audio/performance, Steam verification and two-home reconnect remain unverified. No hosted promotion or live save write occurred. This private authoritative playtest is not evidence of MMO scale or Steam readiness.
