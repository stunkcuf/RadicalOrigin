# Tidewatch Ground Cover R3 — integrated technical QA, graphical HOLD

December 26, 2026 Pacific. This is **isolated source/in-game scene assembly QA**, not a release candidate or owner approval. Live remains 3255, exact 3256 controls remain separately staged. No pack, channel, persistence or server change.

## Actual Art exchange and exact recovery
[Art R3 handoff](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8104708744) directly addresses [R2 pocket integration](tidewatch-cover-r2-pockets.md). Recovered all 27 manifest entries and verified bytes/SHA-256 plus five base source Git blobs. Retain original R2 near oatgrass/heather and legacy rock fallback, original source/editable files and licenses; all R3 original art is untouched. No new backlog family. Art manifest SHA256 `f62cc2f9e0492612e2e4d0e31542439ff81a071b943c6eddecc1d714653baaf8`; four-mesh GLB 2,229,416 bytes SHA256 `a1782466bd2e0ae945d9d09e33ae914622030de4f975616d05d93e6a942d516e`; Art patch SHA256 `7054a196e48c000d4d922d2f90e30b5d5203c19aae8adf10f4ab6655811e2429`. R3 remains exact Library package via Art handoff. No third-party content.

Reconstruct pinned 3256 source then exact Terrain R2, Cover R2, pocket engineering and Entrance R2 as described in [Entrance evidence](tidewatch-entrance-r2-integration.md). Combined R2+pocket ground_cover.gd SHA256 `fa24b19137c35461bc495407bc7b2c41a7ec7621487bb96fce59795fd75ba93a`. Save it as game/tests/tidewatch_combined_r2_cover.gd; apply the exact Art R3 patch, and save resulting file as game/tests/tidewatch_art_r3_cover.gd (SHA256 `74429014ecac1a09ea598edc11c256eb16b55e571aa7b4fc3c0367885914ae2d`). Install exact kit under game/tidewatch_cover_r3/, import Godot 4.8, apply Art import settings and reimport (three 1024² textures with eleven levels each; normal map flagged). Run exact Art fixture on this source. Apply [separate engineering patch](../visual/tidewatch-r3/cover-r3-streaming.patch) to Art-only R3; SHA256 `09eb103ca5826e1c12f1a6760aec8cb5f7356ebeda9a4c77aaf8df439d65e38b`. Applied from reconstructed baseline in temporary root, byte-for-byte matches final tested ground_cover.gd SHA256 `c48de1e4876fe8723c4816e84a65b5d6fc7b1900f9857d77f1d4c11adad6e908`. Install [new engineering fixture](../visual/tidewatch-r3/tidewatch_cover_r3_streaming_qa.gd) as game/tests/tidewatch_cover_r3_streaming_qa.gd. Run with a fresh isolated XDG_DATA_HOME containing cover-r3-stream-qa-; Godot --headless --path game --script tests/tidewatch_cover_r3_streaming_qa.gd (working directory game for JSON file). Re-run Art native fixture, previous combined entrance fixture and exact first_journey_qa.gd with separate disposable save dirs. Source-chain and immutable 3256 candidate not modified.

## Engineering changes and player implications
LOD lookup is one immutable all-or-nothing operation per world. Missing R2 dependency, absent kit, partial kit or displaced/invalid mount keeps complete original R2 representation (not mixed revisions). Shared exact rock material/texture/normal and surface checks; no change to Art meshes or colors. Newly streamed distant cells choose proper far mesh before insertion, rather than redundant near-to-far replacement. Existing cells keep 14/19 m hysteresis from cell bounds; stationary view does not rewrite meshes. Evicted cells hidden immediately before deferred deletion. Same ordinary two cells/frame and cap of 25. Positions, scale, tints, wind shader and culling distances preserved; no new collision or quest changes.

| Cover kind | Exact near tris | Exact far tris |
|---|---:|---:|
| Oatgrass | 163 | 55 |
| Sea heather | 124 | 52 |
| Shale | 248 | 84 |

Rendered Art offline comparisons inspected: shale surface now has believable mineral strata and weathering instead of smooth flat material; far variants keep recognizable silhouette (more angular close up). Source-sampled Blender context is still sparse/flat; not actual Godot scene. Do not publish as game screenshot or call world lifelike yet.

| Location | R2+pockets potential pre-cull tris | R3 potential pre-cull tris |
|---|---:|---:|
| Arrival (121,-52) | 239,591 | 126,599 |
| Approach (135,-36) | 235,711 | 111,623 |
| Approach (150,-20) | 131,241 | 56,181 |
| Approach (165,0) | 70,327 | 30,155 |
| Tidewatch (188,24) | 18,005 | 11,265 |

Arrival 47.16% lower potential geometry (1,768 instances, 69 groups, 45 far groups, unchanged placements); second anchor 52.64% lower. Both crossing modes repeat same counts at all seven anchors. Arrival still ~2.8x original live baseline (45,154). These are counted mesh triangles before native visibility/culling; **not** measured FPS, frame time, GPU draw count, GPU instance buffer, memory or visual fidelity.

## Actual checks (Godot 4.8 headless)
- Exact Art fixture before and after patch: 8,856/8,856 each; stdout byte identical to Art native log. 264 cells/mode, 6,725 original + 135 protected-pocket records unchanged, exact near/far meshes and mip chains. [Raw log](../visual/tidewatch-r3/engineering-native.log).
- New streaming fixture 4,763/4,763: 14 anchor/mode budgets, exact placement/group layout, materials/shadow/geometry, stationary zero rewrites, initial far selection, near/far hysteresis, two-cell cap, immediate hide/free, missing/partial/displaced kit fallback. [Raw log](../visual/tidewatch-r3/engineering-streaming.log), [budget JSON](../visual/tidewatch-r3/engineering-streaming.json).
- Combined entrance/route fixture 14,006/14,006; 29 town collision circles, 12,740 pocket/model pair checks kept. [Raw log](../visual/tidewatch-r3/entrance-regression.log).
- Actual isolated authority fresh first journey 47/47, 9,019 steps: first story, combat, crafting/reward, travel and resume. [Raw log](../visual/tidewatch-r3/first-journey.log). Automated isolated journey, not a human physical Windows session.
- No display, functional virtual display or GPU device available. Headless Art MultiMesh buffer probe cannot read native GPU data. No actual in-game screenshot this run; offline previews inspected only.

## Remaining release and cross-team work
HOLD combined Terrain/Cover/Entrance R2+R3 on actual loaded game same-camera live-vs-candidate, Art eye (143,1.84927,-44) and actual arrival, northern approach, south gate/street and moving player day/night; rock tint/roughness/normal/mips, wind, visible near/far popping, frame-time/draw calls/memory, traversal/interaction, Windows export and existing release gates. Need coherent streets, everyday NPC activity and landmarks, not just more ground cover; Art next street surfaces/daily life, Development integration and actual render checks. Keep original packs exact and current immutable controls candidate separate.

On run start verified exact branch predecessor `4ded399b02c20b0b1d1b72147cd70416c61c262a`, all 128 source-chain patch pins and retained base archive. Public health 200 ready, private native heartbeat 3255 ready with no connected players at 23:30:51 UTC; empty marker read and existing container active. This is only a historical check, not permission to later promote. No live mutations performed; occupancy must be checked afresh for any release.
