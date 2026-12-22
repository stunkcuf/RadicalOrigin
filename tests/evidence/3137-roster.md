# Playable peoples and equipment · 0.31.37

The existing launcher now loads the five approved animated peoples for creation, the local player, other players and the inventory model. The Waystation still hosts the same world on authority 3136. The world and inventory views use the same gear choices. Resident NPCs retain their existing separate art.

![Actorian Rogue with the starter Veilblade](3137-Waystation.webp)

[Inventory](3137-Inventory.webp) · [Equipped chest](3137-Equipped.webp) · [Combat test](3137-Combat.webp) · [Eight characters](3137-Party.webp)

## Verification

- Matched the five GLBs and six equipment meshes to the approved character and gear sources. The PAX, U-X13, Mitpal, Swathern and Actorian skeletons have 56, 46, 27, 68 and 74 bones respectively. Each has three lower-detail meshes per part, sharing the approved materials. Close-up inspection keeps full detail.
- **2,360 of 2,360** checks passed in the mounted client across all five peoples and all four classes. Covered right-hand sockets, the four weapons, two fitted chests, gear removal, character-specific movement, inspection, class attacks, downed and recovered state, and distance changes.
- **24 of 24** checks passed in an isolated rendered Waystation session using the release packs. A saved Actorian Rogue resumed with the Veilblade. Movement used the normal W key. Inventory showed the same rig. A synthetic equipment fixture on the local authority replicated the Sunward vest, Stormthread mantle and removal. A normal key-1 strike changed target health from 152 to 119.3856 and triggered the matching action serial.
- Captures are from Godot 4.8 on Linux with Mesa software rendering. The crowd uses one loopback player and seven locally rendered peers. After adjusting distance detail, the eight-character view fell from 9.49 million to 5.04 million rendered primitives, including terrain and other scene passes. The final software frame median was 439 ms for that view and 536 ms on the close Waystation view. Hardware performance on Windows and multi-client capacity remain open.
- The first render was dark. The Actorian material path now reads the low-value fabric and bark tiles and vertex colors with a separate shader. The original files and other peoples' shading are preserved. Inventory captions were moved apart.
- Private payload readback verified all 135 pieces. The final launcher test mounted the existing world, the 97,020,536-byte character pack and the 48,664-byte lighting and inventory update. It checked the live character resource and detail thresholds. This test used a verified cache. No production player account or invite was used.

## Build record

[Implementation tracker](../../docs/implementation.md) · [Release pins](../../updates/candidates/3137.json) · [Source delta](../../updates/candidates/3137-roster.patch)

Use the cumulative source commit in the release record. The delta includes the import settings and hash list for restoring original GLBs and MeshLibrary resources from the approved combat source. The complete client layer requires the 3136 base, then the private character pack, then the embedded script layer in that order. Future cumulative client exports can fold the final scripts into the content. Keep approved game media behind the existing invitation check.
