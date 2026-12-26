# Build 3253 — Northern Evacuation Relay

**Live:** exact source, native and embedded Windows flow verified; same realm and matching Windows launcher channel 3253. Parent `c6e961c4328c02b161007638fefa86ffd5575ffe`.

## Playable change

Northern Evacuation Relay adds three connected optional personal camp stories (40 total): Astra’s Evacuation Signal (Northroad → Pilgrim’s Rest), Iven’s Refuge Ledger (Pilgrim’s Rest → Westwind), and Lyra’s Hearthbound Names (Westwind → Embertrail). Each requires personally credited named encounters and ordered surveys, with voluntary supplies at the receiving camp. Full reports award a total of 17 Aether, 1,220 XP, gross 8 Dawnleaf, 8 Sunresin and 2 tonics before pledges. Light reports require no supplies; Notes exchange 1 Aether for +50 XP. Ctrl+Shift+Y at a safe stationary camp keeper abandons the current personal route without reward or consumption, permitting another choice. Party plans remain advisory. No new save fields or art.

- Astra: Northroad Colossus, Moonvale Howler and Pilgrim's Arch; Full pledge 1 Dawnleaf + 1 tonic; 6 Aether, 420 XP, gross 3 Dawnleaf and 2 Sunresin.
- Iven: Ironbough Colossus, Timberback Wanderer and western approach; Full pledge 1 Dawnleaf + 2 Sunresin; 6 Aether, 440 XP, 2 Dawnleaf + 4 Sunresin + 1 tonic.
- Lyra: Westwind Revenant, caravan junction and lantern bend; Full pledge 1 Sunresin + 1 tonic; 5 Aether, 360 XP, 3 Dawnleaf + 2 Sunresin + 1 tonic.

J tracks, Y accepts/records/reports, Shift+Y chooses Light, Ctrl+Y chooses Notes, Ctrl+Shift+Y abandons at safe stationary keeper. Existing v17 state and prior story rewards preserved.

## QA

Two heroes with controlled existing earned equipment/stock started at Northroad, traversed the full route continuously (23,068 real authority ticks), fought all five named enemies, personally surveyed four landmarks each, brewed at an actual forge, rested at camp, received personal rewards and persisted cold v17. **288/288 per surface**: exact source, native PCK and Windows embedded bridge. Separate targeted fixture (controlled repositioning, 5,539 authority ticks) also **288/288 per surface**: actual client cancellation handler, older clients, malformed messages, nonparticipants, choices, shortage, failed writes, replay and personal consent. Initial QA identified missing Full XP mapping; fixed and reran exact artifacts. Regression **4,449/4,449 per surface** (Basin Repair 315; Trail Report Choices 414; Field Alchemy Mastery 3,673; First Journey 47 including 9,019 ticks).

Native TLS loopback candidate → compatible 3252 → candidate: three passes on same synthetic award v17 checkpoint, supervised checkpoint and WebSocket upgrade, no ledger change. Restored 125 pinned source patches and verified 495 byte-identical source/config files. Exact native 400/408 unchanged entries; flow 97/105; bridge 6/8; all six original graphics pack pins unchanged. All 78 immutable R2 chunks exact readback. All seven current and candidate Worker modules complete and exact; runtime exports, compatibility, eight bindings, containers and handlers inherited. Candidate Worker version 678bdb73-8251-4217-b8ea-a133ddc4edc3 deployed after fresh authenticated empty occupancy and exact short-lived intent. Native release assertions are not used as QA.

Physical Windows on two external networks, GPU performance, Steam and MMO scale remain unmeasured. No graphics device available; no new screenshot or art. No changes to private media, realm policies, saves or launcher installer.

Artifact pins and source chain: [release record](../../updates/candidates/3253.json), [source patch](../../updates/candidates/3253-northern-evacuation.patch), [recovery chain](../release3253/source-chain.json).

## Live promotion

Worker deployment `fbf1487f-23e6-4274-8ef6-a7e83e9b0286`. Exact native heartbeat ready build 3253 at 2026-12-26T16:34:01.276Z, unoccupied; public health ready; exact promotion marker cleared. Existing app and Durable Object identity retained. All 19 static Git files verified, including exact bridge and embedded flow bytes, before promotion. Channel and docs committed as one revision with optimistic branch lease.
