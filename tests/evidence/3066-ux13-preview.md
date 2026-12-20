# 0.30.66 — U-X13 isolated playable review and exact capacity recheck
December 19, 2026 (Pacific)

## Design gate and source
At run start, the owner-only review records confirmed all six concepts approved, Beacon model approved, Beacon in-game preview pending, U-X13 model v1 disapproved and v2 approved. The exact approved v2 original GLB is pinned by SHA-256 `093d55b1e37ec042f0cb421cc2312b4540b004ca588cf7b01868150120025c79`. The isolated review project imports it unchanged (331 mesh instances as reported by the traversal, 126088 triangles; 2.153 m overall model height). Capsule movement, collision boundaries, orbit camera, neutral floor, lighting toggle and reset are implemented in the source harness. It uses a static model; no skeletal animation or game-ready optimization claimed. Original model source and licensed Godot runtime notices are retained in the private delivery. New art remains off the production game.

Private Site version 5 successfully published from source commit `93e155819795529be0c006805bea4f9ca4885468`. U-X13 in-game revision 1 has its own entry linked to the approved model revision 2 and is pending owner review. Existing owner-only custom access verified (one authorized owner, no external visitors); no access, database or previous review record changes.

## Exact artifact checks
- Godot 4.8 imported model; source and exact Windows-format PCK tests passed all seven checks: mesh counts/scale (separate source hash verification), actual capsule movement, floor collision, orbit/zoom, lighting, boundary collision and reset.
- PCK SHA-256: `178b58865eb02645b56c45ce41b76b660624a946fa49a371f48b57f0a1199608`.
- Standalone Windows x86-64 review ZIP SHA-256: `855736f2cf025650c707f5f20d29eb567e8f1172ad2766c9bb098a30846145ff`, 40785765 bytes; zip integrity and exact pack verified. The existing MIT Godot Windows runtime is reused. Stored in owner's Library and linked by the private portal. No native Windows execution.
- Both the actual preview and published game graphical launch attempted: X11 unavailable, fallback Wayland display not reachable; exit 1. No fresh game screenshot. Prior artwork is explicitly not a game capture.
- Existing exact published 3066 pack SHA-256 `7d8663a62469b945217f31efd7692b87a382ada21facc59463b61341387f41ab`: release identity check and full --self-test passed without script errors/warnings.
- Exact 3066 pack: eight simultaneous local ENet clients, ninth rejected, four-person dungeon cap, three-zone split, paged roster on return, 24 realm chats and exact campaign fixtures passed. Isolated saves; no production identities or progress modified. This is not an external network or native Windows proof.

## Live read-only observation
Public /health HTTP 200 ready; private fresh heartbeat 2026-12-20T06:55:51.454Z reported native build 3066 ready, empty. Same container running since 2026-12-20T05:06:52.484Z (.25 vCPU, 1024 MB RAM, 4000 disk). Worker 48 `8a3a885a-baea-41f0-85ae-1008a0081d36` at 100%; deployment `373d6921-390d-446c-a263-901fb1e8d9b2`; promotion intent closed. No live build change, restart, access/network change or expansion. Current Windows feed unchanged. The design inspection is a separate package and requires no live promotion. Prior compatible recovery remains exact 3064 Worker 47. Native Windows two-home reconnect, graphical proof, Steam readiness and sustained scale remain release blockers.
