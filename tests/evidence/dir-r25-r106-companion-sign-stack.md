# R25 — first-journey co-op HUD / original trail-sign continuity (R106)

**Internal unnumbered candidate HOLD. 3255 live unchanged.** Director [R25](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8251382857); regular-run [ACK](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8252890617). Base R105 at a5f5f32ead02857c351377868560a134d267e859; R101 independent immutable. Scope: small reproduced HUD usability defect in the first original road leg, no map or content change. No release gate relaxed.

## Actual player benefit

At a narrow 960×540 view during onboarding, an actual second local-TLS client's quiet companion card was drawn **over the lower 20 px of the player's HP card**. The HP bar is at y202–209, within the overpainting companion's y201–273. Even the unselected companion card started at y201. Fix: use the existing exploration HP card's bottom + 8 px for the companion panel and distant-companion notice. The sign already used the same stack spacing; it stays put. This is one HUD script only, not an art/terrain/route/quest change or redesign.

Observed panel rectangles (x18, width248; y start→end, actual draw regions):

| View / state | R105 HP / ally / sign | R106 HP / ally / sign |
|---|---|---|
| 960×540, selected | 156–221 / 201–273 / 309–396 | 156–221 / 229–301 / 309–396 |
| 960×540, G deselected | 156–221 / 201–234 / 309–396 | 156–221 / 229–262 / 309–396 |
| 1024×576, selected | 18–83 / 91–163 / 171–258 | identical |
| 1920×1080, selected | 18–83 / 91–163 / 171–258 | identical |

Actual compiled HUD region ownership returns true for all card centers; the gap at x130,y225 at 960×540 returns false, selected ally click row matches relocated graphic. Repeated window resize back to 960 confirms. G deselection leaves the small card in the corrected stack; G reselects the actual peer. The two actual clients remain connected in the same local realm while the main player walks. Candidate normal Leave/Confirm then cached Start Game/Enter preserves same quest/story, commission1, 0.0m position error and another connected peer. Both isolated synthetic v17 ledger byte streams unchanged; startup/fog/world receipts supervised, no player profile edits.

## Original roadside sign fallback, direct Art answer

The exact stock TrailWaymark0 post is still at (23.168142, 0.432663, 30.836708), original label and near-post radius unchanged. Direction rows remain W Waystation ~30 m, E Tidewatch ~160 m, N Lenswatch Camp ~250 m; original approximate trail distances, not remaining quest length. Actual route uses existing Wayfarer turn, starter directions OFF. At R106 T326 the label point is in camera frustum but 22.49m from actual eye beyond original 22m label range: HUD sign panel is already drawn. T407 the actual camera geometry places the label outside frustum at 9.196m eye distance; same sign card remains drawn (y309–396). At T445 as the player walks outside original local sign range the card clears, no forced steering. R105 similarly T396 outside frustum at 9.364m with sign fallback drawn. This is actual runtime panel-region and camera geometry evidence, not rendered label/occlusion/readability or human evaluation. No new Art mount or change justified; prior R1/R2 HOLD, existing 11 roots/anchors preserved. Give Art these samples for real normal-camera observation when available.

## Exact paired scope and recovery

Godot 4.8 headless Linux actual isolated TLS native authority and exact client bridge/6 existing graphic packs + compiled flow. Both clients sign in through Start Game then Enter Eldryth on synthetic after-commission character state (not a new real player or full fresh benchmark). Normal W route following, no injected positions or HUD substitute. First fixture G inadvertently cycled the automatically selected companion off; retained failed logs, corrected test harness only. R106 candidate additionally walks past sign and actual reconnect. No authority source, wire, quest, save, region, audio asset or graphics pack changes; only trial_hud.gdc replaced in native and sparse flow; inherited unchanged bridge resources except embedded flow and its verifier compile. No new numbered build: inherited release_info3257 is isolated/internal, never publish these bytes under that number. Exact four reconstructed bytes verified:

- native.pck 308588e0b3c788d0f483d61861ae5292ef88263558ab8a7aa23e5818126723a9
- flow.bin b28cae9f416f364584227556c74528aed0deceae471ebcee445b71c9793bb907
- game.pck a7fe73779f368b8348c463176a3c0cd342438276da3040da3349dcac581518d2
- authority 007f3b4048664407877be4304c4e5d106c3b8227de05ce9b4325c6d3bae59b80

[Reversible source patch](dir-r25-r106-companion-sign-stack.patch) · [actual rows and pins](dir-r25-r106-companion-sign-stack.json) · [exact reconstructible retained entries, harness and raw logs](dir-r25-r106-companion-sign-stack-audit.tar.xz) (SHA256 f1e50785b34b6b3793dc5f77a1b30f27e4ca15c4c032cecf2cb8264d0261b29a). Rebuild from exact R105 and its retained lineage with included reconstruct_retained.py, original r79 helper/boot and corresponding Godot source. Raw archive excludes synthetic credentials and save contents. Distant companion position is same shared anchor by source, not separately tested in a remote zone.

Start-of-run actual public health 200 ready; authenticated runtime 3255 ready/unoccupied heartbeat 2026-12-31T11:33:52.098Z (~03:33:52 Pacific), no promotion intent, existing deployment/container running, exact branch/channel/launcher pins. Historical observation only, not occupancy now. No R2 staging, account/spend/service, access, persistence, live or launcher write. No physical Windows/GPU, audio, two-home WAN, qualifying normal-speed gameplay capture, or independent human acceptance. HOLD until existing real target and release gates; independent R101 remains first release path. No more identical headless tests or variants. Next existing real target first-session and full motion, including matched sign/Refuge and co-op readability.
