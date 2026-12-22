# Accord Field Techniques · 0.31.33

The class discipline selected in K now changes the earned armor technique on 8. Seal the Threefold Accord, train Signature and equip a matched main hand and chest. Sunward Guard requires Heartwood credit. Stormthread Surge requires Tideglass credit. Hover over 8 for the additional effect and use it near a reachable foe.

|Class|First discipline|Second discipline|Third discipline|
|---|---|---|---|
|Warrior|Bastion Stand|Sweeping Rebuke|Bloodsteel Rally|
|Mage|Astral Aegis|Forked Tempest|Conduit Recall|
|Rogue|Shadow Reprise|Merciless Flurry|Siphon Reprieve|
|Cleric|Dawn Chorus|Rallying Cadence|Beacon's Grace|

The existing cast and cooldown gate all twelve bonuses. Capability 370596 enables them on matching clients. Existing characters keep the same v17 profile and existing equipment. No art or narration changes.

## Reproduction and release

- Apply the [gameplay patch](../../updates/candidates/3133-accord-field-techniques.patch) to cumulative 98baf670d32dd8338711a845145fbd15d726aa00. Resulting source commit 60b22ad769e21963eb3d360e56da84e37b781abd.
- Isolated authority simulations passed 66 technique checks, 77 Accord Mastery, 576 cross-training, 674 class discipline, 73 armor and 615 layout checks. The layout fixture now includes the existing party mission flag. All 19 broad groups passed on source and exported data.
- 31 Threefold Accord checks on the exported pack included v16 migration. Cold 3133 → 3132 → 3133 retained the complete synthetic profile including stage 5, 375 XP and Dawnleaf quantities 1 → 2 → 3. The native build acknowledged the initial checkpoint and completed a local TLS WebSocket upgrade. The bridge mounted the exact cached pack and loaded 3133.
- Read back and verified all 192 parts each for 3132 and 3133. Runtime declarations and eight bindings matched. The private 3132 heartbeat showed ready and unoccupied with no promotion marker at branch 7353e5fee8ced505efebdd41fbd0b47db1cdd7b4. The existing admission drain and target-specific maintenance ran on the same realm. The private heartbeat confirmed native 3133 ready, public health returned ready and the marker was cleared.
- [Exact pins](../../updates/candidates/3133.json) include the launcher bridge, authenticated pack, native tail, reconstructed executable, Worker 5f4209d0-f2a7-4858-b963-49dbb5b29956 and deployment 5954feae-a3f8-41db-93d9-72b25f07f1d9. Recovery uses 3132 Worker 4e23adfc-207b-4388-b0fa-f6db1cbde428 with current durable data. Never downgrade v17 to 3130 or older.

Headless Linux verification only. Live player balance, Windows hardware, two-home reconnect, rendered capture, Steam and load remain open.

## Stonewake handoff only

World and Mitpal concept R1, architecture-stonewake concept R1, model R1 and in-game R2 were approved at review. The [handoff check](../stonewake_handoff.mjs) matched four original models and the context GLB, PCK and Blender source against the R2 manifests. All eleven anchors are distinct. No Stonewake model shipped in 3133. Terrain fit, collision, distance geometry and rendered crowd verification remain open.
