# Build 3194 — Wayfarer Tonic Bandolier

December 23, 2026 Pacific. Existing realm and Windows launcher channel, with v17 persistence. No asset or audio change.

## Play
1. Existing launcher → Start Game → sign in and resume your Eldryth character.
2. Press J → Available → Wayfarer Tonic Bandolier, or I → Equipment → page 2 → select Bandolier → Track bandolier.
3. Complete two personal Lumen Commissions (Steward Ilyra / Renn), claim one personal regional memory, then earn a credited Ashglass expedition victory. You can use F2/F3 to adventure with friends. The rank fits automatically.
4. Press 5 when injured. At Rank I, the base shared tonic recovery is 10s instead of 12s. If the Field Medic Satchel is earned, use F2 Focus + F9 to aid an injured ally. If the Field Rescue Rig is earned, F2 Focus + Shift+F6 reinforces a downed ally. Each valid use consumes exactly one donor tonic; ordinary F6 remains free. Heal amounts unchanged. Existing class sustain uses the same shared clock but its own cooldown assignment is unchanged; existing legitimate cooldown refunds may shorten the actual time.
5. Personally claim three memories and defeat Heartwood and Tideglass as well to master Rank II (8s base). Reopen Equipment/J to view rank; cold resume derives it from your own v17 receipts. No automatic spending or shared unlock.

## Evidence
- Source patch SHA-256 `70262522defff48c0ad19af7aeb3d31c122ba5da728a50450dc339f4d94c93e9`; Git blob `e9eaeb3371361c7f365a67c62dd656fc090a3496`; parent build 3193 commit `15eca26839a232e910bd262bbdcf41479b3949dc`. Exact 66-patch source chain with retained 3128 archive.
- 1,099/1,099 assertions each: editable source, exact native resource pack and exact embedded bridge mounted with the pack. Actual two consensual party members and one unrelated participant walked the collision-guided trail, entered Ashglass, fought guardians and restored all three signals; earned ranks 1, 2 and 0 respectively; town spectator rank 0. Prior commissions, claimed memories and Heartwood/Tideglass receipts were controlled valid v17 fixtures, not claimed as full playthroughs. Real queued self tonic, F9, Shift+F6 and free F6; distinct 12/10/8s clocks, expiration, duplicate requests, donor-only stock and no-effect failed writes. Cold v17 exact profiles and personal route/catalog/log row; older build catalog/clock unaffected. Expected fault-injection message during failed write; zero assertion failures. Rank matrix checks cover all combinations.
- Regression source: First Commission 1,133/1,133 (new hero gets first reward, first story); First Journey 47/47 (walk to second settlement, 9,019 ticks); medic 432/432; rescue 146/146; Ashglass Survey 74/74. Exact native executables 3194 → compatible 3193 → 3194 each started isolated TLS authority, opened existing v17 fixture, completed supervised checkpoint and local WebSocket upgrade with unchanged ledger. No physical Windows or independent WAN proof.
- 401 of 408 resource entries byte-identical; seven compiled scripts updated. Exact prior Linux boot preserved. Existing full graphics pack pins unchanged; flow 880824 bytes / SHA-256 `9c190a82aefefec818fa70409054a2d46f489333cd0e777b0206da61c79c509b` and bridge 889500 bytes / SHA-256 `d65ed9dfb08f726dec8b41d7901f69010cff33d624f285d3c2fd6ec699029496`; both exact Git blob readbacks. Native pack 4900232 bytes / SHA-256 `b6d49a6cd910607d2278f31777848d034174dca200ab3c8946da69e5f07fe8fd`; 75 immutable parts exact R2 readbacks. Native executable SHA-256 `db7e608bf76bd9df749bc3e9f0f9d2e38735895dc814fe5c83ef75e4ffbabaaf`.
- Existing Worker strict version `79bee493-0775-43d4-ba39-71f0c8008781`, deployment `2d237e5d-dfca-4922-9e43-baad96a231b1`; all seven modules complete and exact; runtime exports, named handlers, compatibility, container and eight bindings unchanged. Fresh authenticated 3193 ready and empty before target-specific promotion; verified fresh native 3194 ready, same container application running, public /health ready, own marker removed. No forced player disconnect, new service or schema change.
- No fresh game screenshot: headless executor has no display/renderer or physical Windows setup. No artwork shipped. Rendered UI, model fitting and two-home reconnect are still open.

## Roadmap
1. Single-world launch/resume: exact native TLS and v17 recovery/reconnect fixtures done; two-home native Windows blocked on physical test.
2. Open world/co-op: real Ashglass travel, combat and shared expedition results done in isolated authority; next connected regional narrative and exact art handoff integration after rendered QA.
3. Combat/races/progression/loot/craft/story: Bandolier and earlier expedition progression done, broader meaningful gear and adventures ongoing.
4. Windows patch/Steam: exact embedded launcher patch verified and existing channel promoted; hardware performance/Steam readiness blocked.
5. Persistent multiplayer: same supervised v17 realm, compatibility and receipt checks done; measured population/soak/scale still open.

[Release record](../../updates/candidates/3194.json) · [Roadmap](../../ROADMAP.md) · [Exact patch](../../updates/candidates/3194-field-bandolier.patch) · [Recovery chain](../release3194/source-chain.json).
