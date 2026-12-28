# Tidewatch NPC attention — source-only QA, Dec 28 Pacific

**NOT live, not release build 3256.** Existing branch HEAD before documentation `4e78e3307b4055d6b70f7e7ccc12f781a5dc62f9`. Public health HTTP 200 ready; fresh private runtime 3255 ready and empty at 07:19:52 Pacific; no promotion intent at read. The launcher and exact frozen candidate stay unchanged. No new export, no live operations, no permission/hosting change.

**In progress — isolated game render, not live.** Existing Lost Wayfarer guide, Renn and Vey smoothly acknowledge a nearby hero with a restrained neck-pivot head turn (18° max yaw, 4° nod, 62°/s, 7.5m entry/8.15m exit, forward cone/hysteresis; reset at invalid viewer or region change). Original positions, body/feet/weapon/labels, interaction radius, quest authority, existing other peoples and v17 unchanged. Default OFF, only known PAX/U-X13 head geometry. 155/155 headless, 157/157 actual native Linux software-rendered checks, including two actual hero snapshots, neck pivot, bounds and guide quest acceptance/cold resume with other hero unaffected. 47/47 first journey (9,019 ticks), 172/172 contextual contact and 1,133/1,133 First Commission. Two inspected exact same-camera 1280×720 screenshots show a subtle head turn, not lifelike character/settlement completion. No authored new art or release assigned.

[Before](https://chatgpt.com/library?file_id=libfile_fde3_f-b87fc900faa08191908daa8f43007892_7a2058fbeb108191b2ceecee6a6463f7&account_id=personal) / [engaged](https://chatgpt.com/library?file_id=libfile_fde3_f-fc593c744d008191834aca0a9c70288e_7a2058fbeb108191b2ceecee6a6463f7&account_id=personal) · [source-only increment v0](https://chatgpt.com/library?file_id=libfile_fde3_f-0fd753d087048191b7ffa7702f62f4d3_7a2058fbeb108191b2ceecee6a6463f7&account_id=personal) SHA256 `909f463ace84e12ae932cba1eb4b71a30d2d9f865ee761918ba1cd64cdafc141` · [source, captures, runtime QA and diagnostics v0](https://chatgpt.com/library?file_id=libfile_fde3_f-bc0a61e8d9e481918d81e6cc69ba9263_7a2058fbeb108191b2ceecee6a6463f7&account_id=personal) SHA256 `0ba94fcc22a2a1c92cc1c525790fe1453706e6d7593e9cd67e0175d76c919624`. Four independent pinned v0 byte readbacks match; patch applies exactly on retained recovery29, not frozen 3256.

**Atmosphere follow-through:** 11 reduced real sky lifecycle variants all clean at shutdown; full restrained source 355/355 checks across 10 player cameras and old Sky/Environment weakrefs released after coast-to-reservoir and viewport freed before quit. Two 349,524-byte GL texture teardown diagnostics still recur in full scene, not established as a production leak or cleared. Six prior missing local imports remain. Art #8152707128 strict Landform stencil WIP/HOLD; do not move guide/rest/workstation anchors or add new obstructions; natural neck/motion handoff later after terrain. Fix frozen controls 1024 clipping and complete exact graphical client/source/pack/native/bridge/recovery, physical Windows/GPU and independent two-home proof before promotion. 3255 last verified live, 3256 immutable and unpromoted. No forecast change.


## Implementation / exact reconstruction

- Increment after exact retained cumulative `recovery29/source` and its coastal atmosphere patch SHA256 `2f09d085263c5d9a1992bd3d3a6796537428c2a9c26ca88b62389a2ad1618aa7`. Six paths, 585 additions/1 deletion. Applied with git apply --check and independently applied in an isolated predecessor; all six resulting file bytes match. Production scripts: `tidewatch_npc_attention.gd`, `realm_story_art.gd`, `realm_outpost.gd`; tests: `tests/tidewatch_npc_attention_qa.gd`, `tests/coastal_sky_lifecycle_probe.gd`, `tests/coastal_air_lifecycle_qa.gd`. Default false; no release number reservation.
- Actual guide at (184,0,58) retains 3.5m authority range. Local viewer approaches from front/side, moves behind/out, distant and invalid viewers reset; original exact root, labels, feet, body and weapon unchanged. Only owned head mesh hierarchy is transformed; rest neck pivot retained; a hero may experience a different presentation based on its view, not other heroes' quest state. Matched close camera checks accepted and persisted guide action and rejected remote contact. Actual U-X13 Renn/Vey stations retain their anchors; other geometry excluded. No new NPC, path, collision, save fields or authority mutation.
- Both images raw actual scene fixture captures, not production client and not interactive human proof. Existing model, exaggerated colors, geometry and foliage remain stylized. Small turn visible, no claim of full motion/rig/animation/fidelity.
- Sky lifecycle runs are diagnostic only: 11 variants in small actual render, full scene transition weakrefs null, viewport teardown, still two GL texture warnings. Existing legacy import failures and actual Windows/GPU graphics/performance, dynamic weather/night, continuous graphical first-hour journey and exact release/Steam requirements open.

## Test summary

| Exercise | Checks | Result |
|---|---:|---|
| NPC attention actual headless world | 155 | pass |
| NPC attention actual native software-rendered scene | 157 | pass, two inspected captures |
| Coastal atmosphere full source life cycle | 355 | assertions pass, teardown warnings persist |
| Minimal sky lifecycle variants | 11 modes | reach DONE; no GL leak warning |
| First Journey | 47, 9,019 ticks | pass |
| Contextual contact | 172 | pass |
| First Commission | 1,133 | pass |
| Independent Library byte readbacks | 4 | byte-identical v0 |
| Native Windows / two external homes / GPU / exact client export | pending | not passed |

Next: resolve controls layout and atmosphere diagnostic, Art revised strict stencil when ready; preserve same authority/collision, current exact bytes and existing player sessions. No forecast material change. 
