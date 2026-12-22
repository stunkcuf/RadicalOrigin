# Quests, gathering and ground warnings · 0.31.40

![Broken Circuit hardware at the Relayhaven evidence site](3140-circuit.webp)

[Memory cairn](3140-memories.webp) · [Cartographer Vey](3140-survey.webp) · [Active Lumenstone](3140-ore.webp) · [Reforming vein](3140-reforming.webp) · [Capital Beacon](3140-beacon.webp)

## What players will see

- In the shared world, the three terminals stand at the Relayhaven contacts and the three remembrance stones mark the Ashen evidence sites. The two witnesses at each location stay at their normal positions. The last prop is the evidence itself. Existing regional progress and dialogue remain intact.
- The campaign’s Broken Circuit contract still takes Ground → Source → Return. Names in the Dust still accepts the three memories in any order. Taller fixtures have additional clearance for labels and quest rings.
- Echo Atlas uses the survey desk, frame, tripod and active or saved crystal on each of three pylons. The mining nodes at the Waystation, the 21 trail deposits and nearby wilderness veins respond to the existing depletion timers and player visibility.
- The R2 warning traces the exact caster circle, dashed target circle or lane with a dark edge and a narrow moving timing mark. There is no interior fill. The cast clock and damage calculations are unchanged.

[Lane](3140-lance.webp) · [Targeted circle](3140-pulse.webp) · [Caster circle](3140-shock.webp)

## Test results

| Test | Result |
|---|---|
| Loaded all 21 GLBs, tested distance changes, quests, survey and gathering | 680/680 |
| Checked the warning perimeter on uneven ground for all 18 attacks, normal and enraged | 1,947/1,947 with 154,260 vertex samples |
| Capital Beacon model, beam, four stairways, core collision and return | 496/496 |
| Campaign with all client packs mounted | 19 groups passed |
| Existing regional, field contract and settlement commission simulation tests | 269, 63 and 52 passed |

A new local character completed the full opening, entered Waystation, found Road Watch in the Adventure Log, walked the Tidewatch road to the Lost Wayfarer and opened the quest journal with E. This current-route test replaces two obsolete smoke checks for entry. Those older scripts expected builds 3092 and 3093, timed out during the opening, then attempted a straight walk through a wall and assumed a fixed five-card journal. Their longer reward sequences were not verified end to end.

Screenshots are from the mounted Windows-format content running under Godot 4.8 on Linux. The wide view of the beacon is from its south approach. The graphics driver still reports two 349,524-byte textures at shutdown. No physical Windows play session or multiplayer load benchmark is claimed.

## Release continuity

Keep the native realm on its matched authority pack. The client can reuse the three authenticated 3138 downloads and fetch the field kit. The bridge mounts the current code last, including the measured 1.60 m pier radius. The delivered scripts include the R2 timing marker, label heights, and entry points for current testing. The game ledger remains v17.

Apply the source delta to its pinned parent and restore the exact files named in the field kit SHA256SUMS from Broken Circuit R1, Remembrance R2, Echo Atlas R1 and Lumenstone R2. [Implementation tracker](../../docs/implementation.md) · [Roadmap](../../ROADMAP.md)
