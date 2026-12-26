# 3255 — Crossroads Caravans
Status: LIVE_VERIFIED_NATIVE_HEARTBEAT — 3255 verified on the same Eldryth realm and prepared for atomic launcher/branch publication.

## Player experience
23 total personal craft orders. Select a new order in J → Available → Craft Order → Track; at Steward Ilyra press Q. Craft the exact named Guild recipe (Q while tracking at a forge, or I Materials/Guilds); Q at the specified keeper records both current personal victory counters. Clear both named expeditions in either order, with your own credited participation, then Q delivery at the specified regional guide. The tracked route lists both proofs and guides to the remaining one. Party plans are advisory: no copied proof, no automatic acceptance. Ctrl+Q abandons the current order.

| Order | Workshop | Check-in | Fresh victories | Recipient | Delivery | Reward |
|---|---|---|---|---|---|---|
| Relayhaven Open Signal | Relay Flux Smelting | Astra, Northroad | Ashglass + Heartwood | Cybernetic Archivist | 2 Sunresin + 2 Aether | 12 gross Aether + 600 XP |
| Dusk Freehold Lifeline | Gaia Resin Binding | Lyra, Westwind | Heartwood + Tideglass | Night Stalker | 1 Dawnleaf + 4 Sunresin | 12 Aether + 650 XP |
| Lightbridge Return Convoy | Astral Fiber Recovery | Nim, Embertrail | Tideglass + Ashglass | Spirit-Bound Shaman | 5 Dawnleaf + 1 Sunresin + 1 tonic | 13 Aether + 700 XP |

Existing recipes, story gates and personal destination memory required; no gifting proof. All three give net 35 Aether + 1,950 XP before craft costs and excluding expedition rewards. Routes are optional, session-scoped and use existing 60-minute order window, 10-minute repeat rest; completed balance and XP are durable. No new persistent fields, art, service or access changes.

## Executed QA (per surface: source / exact native PCK / embedded bridge)
- Crossroads Caravans 250/250 each. Real input J Track/Q, starter forge, actual authority movement for hero 1 from forge to Northroad, four-hero Heartwood and Tideglass clears (200 and 244 steps, 4 survivors, real dodge intents and both reservoir valves), Ashglass's three signals and real victory, one correctly credited hero per order, late check-in locks both fresh baselines. Other long-distance locations arranged in isolated fixtures, not end-to-end physical Windows traversal.
- Original Guild Caravans 238/238; Order Forge 2,220/2,220; Field Salvager Mastery 865/865; Northern Evacuation 288/288 (5,539 authority ticks); First Journey 47/47 (9,019 authority ticks). Total regression 3,658/3,658 on each surface. No opening cinematic test or changes.
- Actual personal recipe and delivery persistence, malformed packet and canonical receipt, nonparticipant untouched, old 20-order decoder, hidden job after old reconnect, wrong keeper, early delivery, missing shipment, saturated Aether, duplicate/stale action and replay, simulated craft/delivery write failure preserving proof and balances, cold v17 ledger equality. Native candidate→3254→candidate ran exact Linux TLS startup/ack/loopback WebSocket upgrade with the earned isolated v17 fixture unchanged at each stage. Not a physical Windows WAN test.
- Native PCK retained 401/408 exact entries, changed only seven compiled scripts. Embedded flow retained 98/105 exact entries, bridge 6/8 unchanged. Existing six full graphics-pack pins retained. No new art/asset, no fabricated screenshot: no display or GPU/Xvfb available.
- Exact patch d93ae87967dbfdbfc2cfbe129374977ef7945beac0254925eb39898b8c9c35fe. Retained 3128 archive + 127 pinned patches reconstructed; all 1,738 retained non-generated game files byte-identical to working source. Missing editable original art remains untouched, prior binary resources preserved.
- All 78 exact immutable R2 parts verified readback. Complete seven deployed prior Worker modules matched existing committed source, candidate readback identical to intended seven modules, runtime/container/handlers and all eight inherited bindings unchanged. Public health ready, authenticated 3254 empty heartbeat checked before staging. Candidate version 14a12d2a-6e35-4f81-b009-ab89b153452e. Static commit 87660a7c9ab01a6e21d99f0ecfd60651ed709e57 verified 19/19 exact file readbacks. Fresh empty 3254 heartbeat and exact short-lived target intent verified before deployment; 3255 native ready fresh after deployment, public /health ready, own marker cleared; same existing container/DO, no player interruption observed.

## Exact release pins
- Native PCK 5107336 bytes, SHA256 24587db8c6bcda612de1108eadf12c95d80fc16ca167faa0326ab2c1f637f9be.
- Native embedded tail 5107348 bytes, SHA256 8054f37013321304afdc532fce532dbd7a63042677df1b653fd746e329465386; reconstructed executable SHA256 3389207aca3458ff4dfc16a057333f8c6150e629caa88581ab310a20a0911f10.
- Windows bridge 1130684 bytes, SHA256 5db07aa7f29eb74ad1e2715bc280e62a8308ce47a8fd257d6905d86d7872a2f9.
- Embedded flow 1121868 bytes, SHA256 e4e7db55bf48556ea5fd195e7cd2adc09d352d24a8bb4198a84b5857dc458643.

- Worker deployment 056d0b00-c7f0-4a0a-83c3-3f4115fb319a; fresh private runtime build 3255, ready true, occupied false; public /health returned ready. No new branch, no installation ZIP, no service or policy changes.
