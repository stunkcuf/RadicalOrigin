# Director R24 — first-rest onboarding, exact cumulative R101 (Dec 31 Pacific 02:00 run)

**INTERNAL QA HOLD • unnumbered isolated candidate; 3255 unchanged live.** This is a playable-control/readability increment on the exact held R100, not art integration, motion acceptance or a numbered release. [Director decision DIR-20261231-0154-R24](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8250692899) · [Dev acknowledgment](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8250939707) · [Art exact source/placement coordination](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8251096423) · [R100 base](dir-r23-starter-dodge-tuning.md).

## Player experience and walkthrough

The player can discover and use the existing Tidewatch Refuge hearth without guessing which key restores HP.
- At the first Lost Wayfarer receipt near (181,0,58), the existing next objective still says **Speak to Tidekeeper Orin**. Its short existing reason line explains “Lantern ring: step inside, E restores health.” Only the exact opening story state and immediate 18m approach qualify; this is an optional service, not a mandatory new quest, popup, marker, path or tutorial state.
- At the existing hearth's center (188,0,67), the previous travel/combat hint hid the actual nearby E interaction. When the ordinary witness prompt has already selected this exact rest action/status, the local Tidewatch context now reads **E   Rest at hearth • Restore full HP** when injured or **Hearth • Full health • Walk on when ready** when full. No replacement of actual story, rescue or service precedence, and no action with stale/disconnected/departing snapshot.
- Meet Orin, take a real first Shade swipe (156→140), walk back to the actual hearth, press E, recover 156 without a required tonic or added reward, leave and return to the original first combat. The authoritative E action, rest radius (4m), existing visible 2.8m ring and two lantern posts, terrain, route, collision, story, rest behavior and data schema are unchanged. This is not a new safe combat zone or auto-rest. Art independently owns the original source-only landmark redesign; no mount or expanded placement is accepted by this work.

## Matched evidence: actual compiled bridge + six original full packs, existing authority/source-wire fixture

Same fresh v17 journey, exact R100 vs R101, 1024×576; R101 repeated at 1920×1080. Actual objective, position, HP, input action and UI strings/fonts from the loaded game, no rendered pixels.

| Moment | R100 held | R101 isolated |
|---|---|---|
| Wayfarer accepted T897, (180.740,0,58.215) | Ask what happened when the beacon failed. | Lantern ring: step inside, E restores health. |
| First full-health approach T938, (187.472,0,66.504) | M map • WASD move • T restores tracking | Hearth • Full health • Walk on when ready |
| Orin T1049, (171.103,0,41.522) | Evidence advances; combat context | Same; rest teaching stops |
| First actual Shade attack T1125 | 156→140 HP | Same actual injury, no HP pre-seeding |
| Just outside authority ring T1282, (187.721,0,61.659) | E does not heal | Same; no foreign rest target |
| Injured inside T1300, (187.955,0,66.133) | Tab target • Hold 1 Attack • 2 Skill • Shift dodge | E   Rest at hearth • Restore full HP |
| Accepted E T1301 | 156 HP but travel/combat text | 156 HP and full-health context |
| Cold v17 remove/resume | 156 HP, saved hearth (188,0,67), story1025 | Same plus actual full-health context |
| First Shade defeated after leaving rest | story1033; next Salvager Mara | Same; original 9 durable transactions exactly equal |

The 1024×576 actual font measurement for new injured/full messages is 228/281px, optional reason 269px; HUD sizing only, not visual readability acceptance. E in Journal cannot leak, repeat E at full health produces no added durable transaction/reward; unchanged commission/story, supply/ore/aether state. The subsequent actual first Shade kill uses the retained R100 controls and cooldown, then next Mara. Source-wire runs are scripted causal game tests; not a timed human play session.

Full unchanged starter benchmark regression separately passes at 1024×576 and 1920×1080 with actual commission, three gathers, craft, reward, original guide and NPC contacts, combat/dodge, equipment/relic, next route, 754.08m travel, 16 receipts and cold v17 durable equality (story3199, original quest/reward/equipment retained). Prior range→contact skill receipt and explicit Escape menu combat action/movement isolation also passed, with foe moving independently. Not a claim of full human 15–30min journey or visual quality.

## Exact native TLS authority and compiled bridge (isolated local Linux headless)

Fresh synthetic v17 starter, normal existing Start Game sign-in and Enter, genuine TLS local authority using original pinned boot, actual six-pack bridge/embedded flow, 1024×576. Actual commission accepted, three Lumenstone gathered, seal forged/delivered, Wayfarer at T1150, the account journal closed normally via Esc, then first rest T1201. Orin T1332; actual first Shade hit T1403 156→140; outside-rest T1565 E cannot heal; inside T1590 actual new prompt; E T1592 heals to 156, repeat E at T1604 still full. Explicit Esc/System→Leave→Confirm, normal cached Start Game/Enter rejoins at T1646, 0m drift, story1025, HP156 and supplies/aether/commission preserved; leave rest normally T1681, confirmed exit. Native supervision verified startup plus 8 actual ledger receipts for ordinary commission/story progression and other world/fog receipts with no errors. The full native synthetic ledger **changes** as expected from earning progression; source-wire paired exact equal nine transactions establishes no additional rest receipt. No native cold server restart here; source-wire cold v17 and real same-server native reconnect are distinct.

Initial tests preserved: source-wire fixture used wrong Orin title/read-account step (corrected fixture, no code change). First native pass correctly earned guide receipt but its existing account journal auto-opened; input harness needed to close it before walking. Retained failure and revised harness; final run passed exact same R101 bytes.

## Source and reproducibility

Parent branch `83fb7599ec8d48ae23b90e72cacfef229cc79ba6`, R100 pinned native/authority/flow/bridge. Exact two scripts only: [patch](dir-r24-first-rest-onboarding.patch). Original 410 native and 115 flow resource entries unchanged; same original order, changed compiled `trial_runtime.gdc`, `realm_journey.gdc`; bridge six unchanged entries plus exact changed embedded flow and compiled release bridge. All six full graphics packs and original Linux boot unchanged. The inherited marker 3257 is **not** a new version, frozen 3257 or a promoted build. [Exact SHA256, results and sizes](dir-r24-first-rest-onboarding-summary.json) and [retained sparse compiled entries, source fixture/native scripts, initial failures, raw logs and reconstruction scripts](dir-r24-first-rest-onboarding-audit.tar.xz). Full four output files reconstructed independently from prior exact pinned entries, retained compiled replacements and original Linux boot; byte SHA256 matches:
- Native PCK 5162236 bytes: `d4216eab562cb3ccfa7447e0657bd471c7c1e9a653a5938dcff7ddc3f884f561`.
- Authority 80990224 bytes: `b13dc6b8da99df0e22f6fc80a0255b31bd6aefc2db70a206e0cdeebaf61d52a1`.
- Embedded flow 1397224 bytes: `93ab26639f8c76aa85a538fb42b9b5776c9637ebac936ce66549ec7320f6627c`.
- Bridge 1406076 bytes: `04b3edea351e79bbcc03280ad771e5f6e2e88aecd6586a6f0fc90ae8aa6d316e`.

## Release status, dependency and next action

At run start actual branch HEAD/release chain, launcher and bridge public health ready and exact live channel/bridge 3255 confirmed; independently authenticated private heartbeat at 02:05:51.420 PT read ~02:06 showed build3255 ready/unoccupied, no promotion intent, existing running container; **historical observation only**, not current occupancy. Live launcher content unchanged (1130684 bytes SHA256 `5db07aa7f29eb74ad1e2715bc280e62a8308ce47a8fd257d6905d86d7872a2f9`). No R2 upload, runtime/realm/channel/credentials/occupancy-policy/service/spend/save/schedule/portal/audio change. Frozen3256/3257 and predecessor artifacts preserved.

No graphical hardware here and no continuous usable player-camera capture. Both source-wire and Linux headless native local TLS are diagnostic; do not present screenshots or substitute video. Physical native Windows, real target GPU performance, human complete motion/starter session and actual two-home WAN/reconnect remain unverified; therefore HOLD. No pending owner approval gate. Exact next: from held R101 walk the bounded existing Wayfarer→hearth→Orin route with clearance and actual authority interaction, coordinate exact Town0 lantern/ring source from Art, then first Lumenstone intake only within verified existing placement and safe integration envelope; no assumption of Art readiness or broader new architecture mount. Capture complete real-time in-engine motion on available capable graphics, not low-FPS fallback. Preserve all live release gates.
