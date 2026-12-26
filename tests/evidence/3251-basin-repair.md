# Build 3251 — Basin Repair Relay

**Live:** exact source, native and embedded Windows flow validated; dedicated realm and matching Windows launcher channel 3251. Parent `e664b238eb6de5149064b31638eb2420aee1bf9a`.

## Playable change

Three connected optional personal camp stories, expanding the existing camp journal from 34 to 37 routes:

| Repair story | Route | Ordered proof | Personal material pledge at receiving keeper | Full gross award |
|---|---|---|---|---|
| Sera’s Lens Mending | Lenswatch → Pilgrim’s Rest | Skybreak Lens, Ridgeback Rootguard, Pilgrim’s Arch | 2 Sunresin | 4 Aether, 260 XP, 3 Dawnleaf |
| Iven’s Medicine Pledge | Pilgrim’s Rest → Windward | Pilgrim’s Arch, Pilgrim’s Breaker, Windharp Stones | 1 Wayfarer tonic | 5 Aether, 300 XP, 2 Dawnleaf, 2 Sunresin |
| Maro’s Shelter Stitch | Windward → Lenswatch | Windharp Stones, Windharp Howler, Skybreak Lens | 2 Dawnleaf | 4 Aether, 280 XP, 3 Sunresin |

Start with J, track the named route and Y at the correct keeper. A friend may share the plan from the existing party interface, but must personally accept and survey, contribute to the hunt, and individually deliver the required material. At the receiving keeper Y Full awards the gross materials listed; Shift+Y Light retains base Aether/XP but omits new supplies; Ctrl+Y Notes trades one Aether for 50 XP, omits new supplies. **Every** payout consumes the exact pledge. Full reports for all three total 13 Aether, 840 XP and gross five Dawnleaf/five Sunresin; after pledges the net report-only stock difference is +3 Dawnleaf, +3 Sunresin and −1 tonic, excluding unrelated crafting/combat. Ordinary gathering, trade or forging can supply the pledge. No new assets or persistent fields. Existing session-scoped camp job expiry and rest stay unchanged; committed payouts and debits survive cold v17 restart. Later routes are not auto-accepted or gated on prior completion.

New capability and packet width are independent from the existing 34-route legacy shape. Canonical route and choice opcodes, personal ownership, exact material capacity, receiving keeper proximity, safe claim, failure rollback and replay rejection apply. Required material and shortage status are shown in the journal and tracked HUD prompt. Existing route IDs and prior report choices preserved.

## Exact tests

| Suite | Checks per surface |
|---|---:|
| Basin Repair Relay | 315/315 |
| Basin Watch | 333/333 |
| Trail Report Choices | 414/414 |
| Field Salvage Sorter | 1,962/1,962 |
| Guild Caravans | 238/238 |
| First Journey | 47/47 |
| Regression subtotal | 2,994/2,994 |

All three surfaces passed independently: exact recovered source, exact native PCK and exact Windows bridge embedded flow over prior resources. Focused journey: two consenting heroes with independent acceptance, six personal surveys each, three genuine named cooperative hunts (Ridgeback 75, Pilgrim’s Breaker 108, Windharp Howler 75 ticks), walked all route legs and receiving camps, actual camp rest, six individual reports, 12,507 authority ticks. Controlled starting pouches and specific shortage/full-pouch tests were seeded only in isolated fixtures; actual ordinary camp forge brew made one tonic from two Dawnleaf + one Sunresin and the Notes report consumed it. Observer denied even at hunt site, legacy 34-route view denied new accept/claim, all three options blocked on missing donation, full payout capacity denial, actual failed write leaves proof and stock unchanged, exact subsequent Light/Notes/Full awards, replay and cold v17. Actual client journal/HUD checked for route, material cost, shortage, next-route suggestion, ordinary and modified Y keys. Prior 3249 test's malformed plan assertion now uses the old generic invalid label (new repair routes have a distinct valid party alias). Three complete TLS loopback probes on candidate → compatible exact 3250 → candidate using the same isolated existing v17 ledger, successfully checkpointed and unchanged receipts. Headless/loopback, not physical Windows or WAN scale.

## Recovery and exact artifacts

123 independently pinned source patches from retained 3128 archive, 334 byte-identical tracked code/config files; 252 retained prior generated UID extras. Exact patch SHA-256 `67ce38285b9d9b40a3a7a3c2103ac833e54e1c5757bb964581eb32f6d64403d8` (Git blob `1b68158716e0566aa2bf3bcc2895171b2beea63d`). Native PCK 5095144 bytes SHA-256 `d24ea2356e9d6768d3464acfde33da018a093dd370720f2903a54906e666c835`; 400/408 unchanged resource entries, eight compiled scripts replaced. Embedded tail 5095156 bytes SHA-256 `2f5e0cbcd8db97827d5b00794da1cd1d466b2fd518ed45de58398dfe2194c522`, Linux executable SHA-256 `66e1217c47ce9b51e80ac2401c843ca0a0735b2ffbdae569d752a9cf9d4c3199` with immutable prior boot except its pack-size field. Windows bridge 1118492 bytes SHA-256 `555361a38ee494680c98a919af9678102c673249e89e141d0279d87ae09ecbb0`, embedded flow 1109676 bytes SHA-256 `68227b19d7c458432fa273c67623691dc2035676886a72ef0224c0f0f445659e`; 97/105 flow and 6/8 bridge entries byte-identical, six graphics packs unchanged. All 78 immutable R2 chunks exactly read back. All seven current Worker modules matched committed files, complete candidate Worker readback matched all seven modules, runtime exports/containers, handlers and all eight inherited bindings. No new art shipped; no fresh rendered screenshot, display/GPU absent. Native Windows two-home connection, graphical QA, clean updater and Steam packaging remain open.

## Live transition

Verified actual branch head, current Worker version, public ready health and fresh authenticated private native 3250 ready/empty occupancy; marker absent and the same existing container application/DO. Existing Worker upload inherited all runtime and bindings. The target-specific short-lived promotion intent was verified and Worker deployment `23191031-f3de-428a-9c81-e59c225fcde8` activated exact tested version `69a7e38a-955e-4a22-82ad-31e7b60449dd`. At 2026-12-26T14:41:02.428Z the authenticated private heartbeat showed native build 3251 ready true, occupied false; public health independently ready. Cleared only this run's exact marker and verified absent. The same realm and v17 identities/saves, inactivity lease, alarm and cron were preserved. No new service, access, policy or purchase. Launcher channel advances atomically only with matching bridge, patch and evidence; static commit `c95af04a4ecdfad675cffe4bd266207c0b424ff8` had 19 exact readbacks.
