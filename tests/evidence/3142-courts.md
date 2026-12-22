# Ashen Court and Order’s Threshold · 0.31.42

| Actorian Rogue in Ashen Court | U-X13 in Order’s Threshold |
|---|---|
| ![Rogue faces the remembrance monument](3142-ashen-player.webp) | ![U-X13 faces the ring spire](3142-threshold-player.webp) |
| [Walk through the gate](3142-ashen-arrival.webp) · [Look down the street](3142-ashen-street.webp) · [Return](3142-ashen-return.webp) | [Walk through the gate](3142-threshold-arrival.webp) · [Look down the street](3142-threshold-street.webp) · [Return](3142-threshold-return.webp) |
| ![Ashen Court from above](3142-ashen-overlook.webp) | ![Threshold from above](3142-threshold-overlook.webp) |
| [Entry](3142-ashen-gate.webp) · [Hearth house](3142-ashen-square.webp) | [Entry](3142-threshold-gate.webp) · [Houses](3142-threshold-square.webp) |

## Where to look

- **Ashen Court** at X −3980, Z −3320 has ten homes, including the smaller corner residence, and the remembrance monument. The unplaced shelter stays out.
- **Order’s Threshold** at X 10500, Z −1650 has ten buildings, the ring spire, four wall panels and two separate gate piers. The approach remains open overhead. The standalone full arch and extra pier were outside the walking handoff.

## Verified against the release packs

The screenshots come from the packaged client with the game terrain, town renderer and player rigs. The test places the camera at known points and runs the player through the gate using the movement simulation. No design-review scene or painted replacement is used. These are controlled local captures, so they do not establish remote latency or native Windows frame rate.

- Both handoff archives and all 20 placed source GLBs matched their expected digests. The test checks all 28 placements against the supplied transforms, mesh triangle counts and ground contact.
- 10,178 checks passed headless and 10,434 with rendering. The two routes included the gate, guard, cartographer, innkeeper, quartermaster, artisan and rest point in both directions. Walk and sight checks use the same ground-level footprints on the client and authority. The tests also exercised escape from pre-existing positions inside the buildings.
- Buildings change to distant geometry beyond 70 m and back within 64 m. The harness verified the transition, unloading and return, the 11 Stonewake placements, the existing campaign and the exact launcher.
- All 19 campaign groups and 13 authority groups passed. Four alternating v17 save runs across 3141 and 3142 preserved profiles and the single award. The native authority accepted a local TLS 1.3 connection. All 201 authority chunks and 35 town chunks passed digest verification.
- The first campaign run on the shared builder exhausted available memory. Releasing generated import caches allowed the complete rerun. The software renderer still reports two 349,524-byte texture allocations at shutdown. Windows hardware, remote co-op and long-session memory behavior remain open checks.

The launcher uses a 7,772-byte bridge and a 24,722,152-byte town update for clients with the previous layers cached. See [the release manifest](../../updates/candidates/3142.json) for exact hashes and the patch history.
