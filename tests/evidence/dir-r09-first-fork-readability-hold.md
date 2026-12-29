# R09 — first exit/fork readability, manual continuation (Dec 29 2026 Pacific)

**Isolated source candidate HOLD; no new release number, no visible live increment, no playable footage.** Director [DIR-20261229-1047-R09](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8196217808) · [manual ACK](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8197228005) · [direct Art response](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8197479854).

## What a player should see, and what was actually demonstrated

At the first exit toward Tidewatch, the stock world-sign Directions label was in normal camera projection but had its range overridden from authored 26m to 22m. It only qualified at the turn itself. An isolated default-off candidate changes **only the existing TrailWaymark0 Directions label** to 36m end range and .00080 fixed-size pixel scale (stock .00065; same 42 font, 9 outline, range begin 3.25, margin 2, same world anchor and west Waystation/east Tidewatch/north Lenswatch text). This should give an earlier chance to read the fork without UI arrows. Actual recognition, legibility, low-resolution fit, scene aesthetics and target GPU are **not demonstrated**.

Matched fresh isolated v17 profiles placed at prior accepted delivery position (-5.514,0,10.620), actual authority movement via game input, encode/decode compact recipient and native world/render state along existing route to (14,0,24), (26,0,24), (82,0,17). Directions remain OFF, 91.840107m each, 47 matched exact positions/camera/ticks, exact cold fixture ledger unchanged; did not earn a new quest reward or rerun the full first session. Source-time scripted 20Hz authority/three render updates per step, original 10m/5.2m normal chase camera with steering yaw. Headless 64x64 actual native camera projection plus calculated 16:9 coordinates (1280x720 and 1024x576 logical, not physical UI or pixels; square projection agreement <=0.000697px). Terrain visibility is sampled mounted-vertex piecewise planar interpolation and non-terrain world AABB segment intersections, **not actual framebuffer occlusion**.

| Approach | Stock (candidate false) | Sign-only candidate enabled |
|---|---:|---:|
| First sampled qualified center point | (13.884,0,23.920), tick153 | (3.954,0,17.112), tick86 |
| Camera distance at first sample | 21.586m | 34.361m |
| Logical 1280x720 label center | (682.18,174.98) | (685.14,177.80) |
| Logical 1024x576 label center | (545.74,139.98) | (548.11,142.24) |
| Qualifying exit-approach samples | 1 | 7 |

Qualified means center in logical frame, nominal range, sampled terrain clearance and no sampled non-terrain AABB blocker. These are source measurements, not video. Min sampled clearance of qualifying approach ~4.262m. Stock and sign-only candidate have unchanged exact mesh arrays (including colors, normals, indices), same surface/material, no second terrain mesh cache; unchanged sign geometry/materials, other sign range and stock directions state. Same 115,881 basin vertices / 691,200 indices / 230,400 triangles / 1 surface; sampled mounted vertex source-height agreement <=2.361e-7m.

Exact existing sign root (23.168142,.432663,30.836708), label world (23.168142,4.632662,30.836708); 4 meshes, 8424 triangles, 25 surfaces, 12 materials, 10 distinct stock 768x768 textures, zero collision nodes; local bounds X[-1.57337,1.58479], Y[-.0408,3.7503], Z[-1.58411,.70376]. No expanded footprint, new asset, textures, camera, interaction radius, quest, navigation, authority or save edits. Sign-only source candidate is default OFF and not in frozen compiled packs.

## Road experiment HOLD — precise fail and stop

A separate connected compacted-earth centerline/shoulder recolor on original BasinGround attempted the existing 14,20→14,24→26,24→82,17 trunk. First pass changed 158 palette vertices in X10..80/Z14..28 but stock normals were re-encoded while rebuilding ArrayMesh; failed strict non-color array equality. Second pass duplicated original packed surface and attempted exact color-attribute region update; headless readback showed **zero** color changes (not proven renderer support), so failed intended palette. No visual acceptance, no new terrain variant, no further iteration. Both exact failed patches, logs, raw reports and fixture source preserved in diagnostic archive; road treatment excluded completely from the separate sign-only candidate. Next road design scope is whole existing route material/scene treatment measured on a real target, not repeated tiny recolor work.

## Reproduction and exact source chain

Regular parent df13feef23c670befba1f578c54bc5ad1dfbdab0, with previous cumulative source and recovered frozen bridge/flow from 3257. Baseline cumulative trial_runtime.gd SHA256 bf5a5c0cf067ae25455f4527541bd5ba09d12523d6ab6015f2bdda2c9a1c4ab6. Apply the unnumbered [sign-only WIP patch](../../updates/wip/dir-r09-first-fork-label-wip.patch), SHA256 c1b40083d30df92d5b939c5860bceff8e51a0384beae9fec9fb007d4e6bc5c18; checked exact reapply to SHA256 a5264aeac81afc6ac695052e81f00b1b6192e3fd199a94c420a9c029c6ef2898. Stock report used initial road-candidate source with WIP=false; no actual differing arrays, label or route. Sign-only report used final candidate enabled. Existing six graphics pack pins and embedded flow SHA256 07ad13747cb07001f57ef6ac76369958693d13141cdd59156fdc732af0e8548a verified at cold, warm and corrupt-cache recovery; no changes to packs, native, Worker, launcher or channel. Source overlay only; exact current mount harness [here](dir-r09-first-road-pack-verify.gd), [final fixture](dir-r09-first-road-qa.gd); original first palette fixture retained inside failures archive. Prior exact recovery and dependencies in [R09 prior run](dir-r09-dodge-rejoin-forge-route-hold.md).
 
- [Matched stock raw data](dir-r09-first-fork-before.json.gz) SHA256 1605ee4bf117b6edb5b1b7e1f7ddebec149cf3d2d04eecaa3438a2d6dc8d6af3
- [Matched sign-only raw data](dir-r09-first-fork-after.json.gz) SHA256 614e950dbfb9275701bf9dc89ed4e7ed319fa1acb1b94a4f400103e72f017b32
- [Exact failed palette passes and failures](dir-r09-first-road-palette-failed.json.gz) SHA256 2504af7ccdc214fd46cd0dbde814a0ec74563d143d7f6b4d26ec442e4ccfb631
- [Matched tool logs](dir-r09-first-fork-matched.log) SHA256 11472a3a16d1cd80833cc389ea095974e08f3409f41e5c9ac0a6c63d6de26127

## Live and next

At start, independently authenticated 3255 ready/zero connected heartbeat 11:23:52.037 PT, observation 11:24:18; public ready 11:23:16, private intent 404, existing container active 1/starting 0. Occupancy is only that observation. Same Worker version, deployments untouched, frozen 3256/3257 and Windows channel 3255 unmodified; no live update or new staged release. No /dev/dri or physical Windows/target GPU/two-home evidence. No screenshots, fixed-step or low-FPS footage presented. Next highest-impact gate: actual normal-speed, uninterrupted first delivery→route→fork→Tidewatch entry walk on real target with existing labels and route readability, compare candidate without navigation aids; if unavailable continue independent controls/combat high-impact source work rather than another cosmetic road pass. Full native/persistence/TLS/receipt/hash/recovery/occupancy/intent gates remain.
