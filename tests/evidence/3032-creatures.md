# 0.30.32 Creatures of Eldryth — December 19, 2026 Pacific

Starting remote head b44069fe6207ff5ac33c25bcd2bf94db896942db. Six authored modular wilderness species were exported from Blender as original GLBs and attached to the existing animated creature joints. Enemy health, targeting, AI, combat rewards, campaign state, realm identities, save schema and server policy are unchanged. No user save was opened or reset.

## Exact exported pack evidence

- Godot 4.8 imported all six models and exported the Windows pack. Creature QA verified six shared imports, 20 named joints per species, nonempty meshes, bounded geometry and live joint animation. Nineteen isolated exact-pack regressions passed: crossing compatibility, bridge routes, action bar, ground cover, wilderness density/journey, Sky Ray, wild hunts, trail patrols, field rewards, targeted combat, supplies, inventory, equipment screen, trail waymarks, regional chart, loot, wardrobe and creature models.
- Exact final-pack fresh Actorian Mage Vael entered the local authority, approached a naturally spawned Howler using normal movement, selected it with Tab and used actions 1/2. Server-owned health fell from 254 to 194 rather than a one-shot. A separate running-world visual inspection captured all six exact imported species. The full exact-pack equipment journey also completed harvesting, combat, personal loot, filtering, lock inspection, forge tracking, brew, commission reward, Bulwark forge, stow, free re-equip, exit and resume with the same gear and stock.
- Full self-test passed campaign, realm persistence, eight-player capacity and ninth denial; this is regression coverage, not a new scale claim. Release identity and Worker contract tests passed. Exact supervised native TLS 3032 → 3019 → 3032 cold recovery retained the same v11 identity, resin, Aether and commission.
- Current and preceding launchers passed offline, corrupt/partial patch, repair, local HTTPS update, restart and no-redownload checks. The private invite transferred without being committed. Godot ran on Linux with the software renderer; VSync warning and two 349,524-byte texture leaks on shutdown remain. The Windows executable was not run natively on Windows.

## Artifacts

- Windows game pack 7,252,564 bytes, SHA-256 `54bf13975dc201733e5a9deb1011ea74ed6c224b13c549df51ed52cb2d4d1e63`.
- Native tail 7,252,568 bytes, SHA-256 `76cdd22e6c757eac85daa1dc1c1ba859d17347e9ba9562acf87e5aa2dfcc7482`; reconstructed authority SHA-256 `7b0b224467412ba6f7d3d010e14b532f3c14fd12fcc2794bb229d9593395c902`.
- Windows x64 ZIP 45,045,138 bytes, SHA-256 `4901c2884cb4b964edab919cd9a076897f49821a5deb012fbed90111dbd8ee2e`; clean extraction and bundled pack identity verified. Invite is not stored in Git.
- Hosting: no live calls or changes this run. Last observed 3019 deployed/stopped, 3016 last game-ready proof. Two-home native Windows reconnect remains pending. No deployment, reset, spend or access-policy change.

## Honest art boundary

These are stylized rigid-part models with authored silhouettes and shared modular animation, not weighted skeletons, hand-painted texture sets or final boss art. The four bosses retain their previous procedural presentation. Next art work should pair richer enemy animation/audio/impact feedback with meaningful habitats and encounters rather than producing isolated gallery assets.
