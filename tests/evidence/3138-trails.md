# Wilderness routes and Astral · 0.31.38

![Skybreak Lens on the road to Reedlight](3138-skybreak.webp)

[Windharp Stones](3138-windharp.webp) · [Pilgrim’s Arch](3138-pilgrims.webp) · [Waystation road sign](3138-waymark.webp) · [Astral lance pose](3138-astral.webp)

The three R2 relics occupy their existing supply sites. Each ring has six piers aligned to the slope. The relics keep their reviewed suspension above the path. The supply point is still at the center. Two- and three-way signs use the existing route names, distances and bearings.

Astral now uses a separate 32-bone rig per enemy. Walking follows distance travelled. Collapse and Prismatic Lance sample the existing cast timer. Only a completed attack starts recovery. The recovery marker uses inactive cast slots and expires without delaying pursuit. The old decoder still reads the same row width.

## Packaged checks

- 484/484 route and placement checks. Verified the 18 piers, five trail approaches, three sweep radii, escape, blocked sight through stone, interaction range, streaming and the 36 arrow bearings across 15 forks.
- 124/124 Astral checks. Tested six clips, normal and enraged windup, actual damage, interruption, recovery, travel, eight independent rigs, malformed receipts and an older client decoder.
- The installed-launcher format mounted all three exact packs from a fresh synthetic cache. The base holds the authority and shared game. The character layer is reusable from 3137. The final layer contains the trail art, Astral and current script overrides. The two previous presentation fixes are included.
- The three-layer campaign passed 19 test groups. The authority base passed 13. The server-only base omits client art and cannot run the graphical campaign alone. The release executable passed an isolated TLS connection. A synthetic ledger retained its characters, gear and awards on 3136 → 3138 → 3136 → 3138.
- Captures are from the packaged game in a Linux Godot 4.8 graphics run. The last view places an Astral in a test pose at the arch to inspect its rig. That is not a new spawn point. The graphics driver still reports two 349,524-byte textures at shutdown. A physical Windows frame-time test is outstanding.

## Earlier integrations

Tested in the 3137 mounted client before the wilderness update. Matched 32 GLBs against handoffs for the five settlement and camp kits plus Dusk. Relay passed its motion and packet compatibility checks.

| Integration | Checks passed |
|---|---:|
| Gaia R2 | 4,542 |
| Tidewatch R1 | 4,002 |
| Luminara R1 | 1,208 |
| Relayhaven R1 | 2,998 |
| Frontier camp kit R1 | 3,826 |
| Dusk R1 | 2,942 |
| Relay R1 | 107 |

[Implementation tracker](../../docs/implementation.md) · [Roadmap](../../ROADMAP.md)

## Reproduction

Apply the 3138 source patch to its recorded cumulative parent. Restore the GLBs from the wilderness-context-r2 and astral-motion-r2 handoffs to the corresponding game asset folders and verify their SHA256SUMS files. Run an import with Godot 4.8. For the shared pack exclude the five player rigs, character detail libraries, review gear, wilderness_r2 and astral_r2. Export the Windows patch against the new shared pack followed by the 3137 character pack, with all assets enabled. Verify the three hashes before mounting in that order. Keep the large content in authenticated storage.
