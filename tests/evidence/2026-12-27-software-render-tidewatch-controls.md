# Dec 27 Pacific — actual Godot software rendering, Tidewatch and Settings source QA

Status: **Source-only; no release assigned, no state change**. Existing 3255 channel and Worker; exact staged 3256 candidate held. Snapshot HEAD e9b942b23fab9c3d70fd0d2506844fe80151f8b4; source candidate blob a6a09a331ded65107a28c4aaff3562049b5f7aea; Windows channel blob cf847ec51c380ac455316b5c13ee76f17b67bb6e. Public ready; fresh private runtime 3255 ready/empty at initial check, no promotion intent, existing container. No deployment, no launcher mutation. 
   
## Actual render / limitations
Godot 4.8 OpenGL 4.5 Compatibility on Mesa llvmpipe, isolated authenticated temporary local X11, Dummy audio driver only, no Awakening invocation. 12 original 1280x720 renders from actual TrialRuntime.switch_zone(true) and matching shared camera eye/focus. Actual recovered source and its own terrain, water, lighting, scene graph; no HUD/avatar/online session asserted. Three material instances: legacy Uplands, R3 old meadow, R3 Meadow R1. Density change NOT mounted. Recovered partial source missing five prop/LOD imports: lumenstone active, survey desk/frame far, waymark-three and skybreak-lens; repeated missing-resource warnings/errors, full six production packs not mounted. Shader renders observed, not shipped-client exact composition. Road crest has flat blue water and hard shadows; near canopy forms use radial_segments=6 cylinder mesh in Reach. Surface improvement alone not clean/lifelike benchmark. Art handoff priority: believable tree/canopy and ground-cover composition, exact placement and road/quest clearance, instancing, LOD/mip and Windows budgets. No tree/shore/water changes this run.

| Camera | Legacy 3-frame wall ms | R3 old | R3 R1 | Visible draw calls (all three) |
|--|--:|--:|--:|--:|
| Arrival | 1197 | 878 | 907 | 359 |
| Quarter | 726 | 842 | 963 | 388 |
| Mid | 792 | 1259 | 1061 | 556 |
| Crest | 802 | 889 | 840 | 559 |

Single three-frame software draw samples only (~242–420 ms/frame), not comparable production Windows GPU benchmark; no hardware memory or performance claim. Actual material detail and foliage deficiency verified visually. No density promotion. Source-only surface patch 585d2bcbb377fa1683087db16efd6a2d61e1741711e7df223c28404274075e39.

## Controls
Exact staged 3256 six restored relevant source pins from existing source chain (verified Git blobs); exact compiled flow bytes recovered (1,340,132; SHA256 218c7fc66fe42d484798ed8571f4f5f942d79c2115038af1c7ff6cf67fdf0d70) but NOT mounted in these captures. 26/26 staged UI interaction assertions, actual pointer accessible mouse combat link and toggle; visual 1024×576 clipping of bottom controls and old J Next adventure legend. Hold persists. 
   
Incremental UI patch **after** cumulative R1 (SHA256 0ca7838ae4ea1a7a3862055f40da466a7b6087ef9fa3c10d7b1693b0cfdba014), not standalone and not a new immutable 3256. Pre/post game.gd Git blobs 5791721fcaece1e30a34987282a34392453e19fb → 9b60c9be297cc81791dc135b5246970703977ab2. Scroll bounded to short screen; Back pinned outside scrollbar and always visible; concise legend E Interact / J Journal; mouse labels aligned. Existing setting callbacks and all game/authority scripts unchanged. No settings audio interaction tested.
   
- Rendered source incremental UI 43/43: 1024×576, 1280×720, 1920×1080; link and toggle via actual viewport pointer, wheel scroll reveals lower controls and Back works after scroll, checked captured pixels.
- Headless regression 1,290/1,290: Settings geometry 42, mouse 52, dodge 539, buffer 33, click-walk 101, click layout 36, E/J context 89, contact 172, adventure controls 226. Correct isolated fixture flags; no live connection. No export or physical feel verified.
   
## Art cross-task
Art comment 8138920273 / version-0 PAX Vanguard Articulated Grasp R1 manifest: 2,376 native receipt rows, 9,504 nonleather tests zero, LOD2/Far leather intersections regress and close-up pinching persists. Agree bounded art palm/MCP rest/skin revision: Index/Middle fixed origins 5.079/16.668 mm radial inside 19 mm core. Preserve wrist, weapon/socket mount geometry, root, authority, timing; require same style mounts, no unaffected matrix change, no reduced LOD regression, full contact visual/armor/motion. R1 not applied. Focus actual route tree and meadow cohesion, not counts. 
   
## Private reproducibility pins
- Radical_Origins_settings_scroll_increment_over_3256_cumulative_R1.patch, v0, 3257 bytes, SHA256 a13bd9f357c7e685bcd1e2bb64e1595c8cbdff57dd60891d33319f2f2527c230, Library libfile_fde3_f-4081e68a5b308191a760f1f9bd405c93_7a2058fbeb108191b2ceecee6a6463f7.
- Radical_Origins_3256_Software_Render_QA_and_Settings_Source.tar.gz v0 13,645,885 bytes, SHA256 efbac3e77e7ff7b58b859258c827321774777fb68201d5d6bbcdb1276b642e61, Library libfile_fde3_f-f354c885e5588191a4ce8a762e9b1bbd_7a2058fbeb108191b2ceecee6a6463f7. Original images, source fixtures, logs, SHA256SUMS. All 47 archive members validated after private byte-for-byte readback; all five saved deliverable files matched.
- Before, after, compact settings source screenshots separately retained in private Library; not live screenshots.

Next: cumulative candidate rebase/export under newly assigned unique build (no 3256 reassignment); exact native TLS/bridge/recovery/Worker and full graphical QA, occupancy + intent safety gate; independently continue renderer and organic scene improvements. Physical Windows/two-home/performance and scale remain unverified. No schedule or forecast change.
