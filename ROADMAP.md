# Radical Origins / Eldryth — Development roadmap

**Current live launcher: 0.31.62 (3162) · Dedicated realm: 0.31.62 (3162)** · December 22, 2026  
[Latest live release evidence](tests/evidence/3162-full-kit-orders.md) · [3163 staged candidate (realm occupied)](tests/evidence/3163-steady-expeditions.md) · [Release record](updates/candidates/3162.json) · [Complete prior roadmap and release history](ROADMAP_HISTORY_THROUGH_3150.md) · [Approved asset implementation tracker](docs/implementation.md)

This is the active development checklist, not a release log. Work down the priority queue. Keep approved art production in Design Review; integrate exact game-ready handoffs when available and verified. A feature is not done just because it has been designed, coded, or tested in isolation.

## What is in the playable test game

| Area | Current verified baseline | Remaining gap |
|---|---|---|
| Shared world | Existing launcher, secure dedicated realm, v17 persistence, isolated multiplayer and cold recovery | Independent Windows connections; reliability and measured population scale |
| Exploration | First Journey guides a fresh hero through Tidewatch, first earned equipment and a second settlement; fog, seven regional stories, local collision-aware objective turns and repaired trade-trail graph | Physical newcomer play; more seamless landmark-led travel and exploration |
| Combat | Class kits, held strikes, cooldown buffering, telegraphed encounters, earned mastery; 3154 combat readouts and danger/cover guidance; 3155 targeted Warrior ally guard and Cleric mend; 3157 Mage Spellbreak and Rogue Disrupt; 3158 actual party protection and interrupt class-trial credit, ally danger timing | 3163 staged: fixed phase health and measured solo/duo/trio/full-party balance; regional balance, latency and accessibility remain |
| Equipment | Crafted chest/weapon pairing, relics, full-kit tracking, charms with personal chapter attunement; 3156 story-linked personal recipe goals and earned materials; 3159 exact-quantity tonic crafting, local trade-result preview and whole-ledger persistence validation; 3161 exact quantities for all five workshop recipes, shortages, result capacity and requisition credit; 3162 full-kit chest/weapon/relic order, nine baseline comparisons, exact deficits, atomic craft and free refit | General item template/slot architecture, wider material economy and horizontal progression |
| Co-op | Parties, plans, selective rescue, story pacts, mentoring, ForgeBound equipment expeditions and leader-planned cross-region Story Journeys (3153), focused ally support (3155), Chapter Trail kit advancement (3156), mixed-class contribution and personal role rewards (3160) | Broader multi-region adventure variety, full campaign and physical multiplayer validation |
| World assets | 42 available approved handoffs published and retested | Approved Lumenstone R3 staged; exact incoming handoffs need implementation and QA |
| Release | Existing integrity-checked Windows launcher channel; isolated native authority tests | Physical Windows hardware, graphical profiling, Steam, external WAN and scale evidence |

## Active work queue (highest priority first)

| ID | Status | Roadmap item | Acceptance gate |
|---|---|---|---|
| R01 | **Shipped / headless gate passed (3156)** | Connected regional story and cooperative equipment advancement | ForgeBound (3151), Party Story Journeys (3153), focused ally aid (3155) and Chapter Trail (3156) shipped. Two actual regional chapters with guardian combat, mixed-progress reconnect/mentor eligibility, personal material receipts, commission prerequisites and crafted matched sets passed on the exact compiled authority. Two independently connected local clients confirmed goals and claimed/ tracked recipes. Physical Windows/WAN and full-campaign coverage remain in R09/R11. |
| R02 | **Shipped / headless gate passed (3152)** | First-hour adventure | Fresh test hero completed Tidewatch, forged a relic and walked to a second settlement using personal guidance; source and exact packaged checks passed. Physical Windows newcomer play remains open. |
| R03 | **IN PROGRESS — 3163 staged, safe promotion pending** | Combat and class depth | 3157 full Convergence trial; 3158 Heartwood and Tideglass cleared by four classes, eight telegraph dodge intents, both Tideglass valves, three earned durable class-trial bonus receipts and no duplicate payment. Controlled fixtures verify all four support-role proofs and rejection of nonparticipating, expired, or unrelated guards. 3163 staged: 609/609 benchmark checks on exact 3162 baseline and exact new compiled native/embedded bridge; four class solos, two duos, trio, four classes, partial-dodge fixtures and idle camp observer. Solo unchanged, group HP factors 1/1.6/2.2/2.8 locked at phase start. 144 phase-health checks and 146 real cooperative dungeon checks passed; no new data fields. Wait for fresh empty realm before publication. Next regional encounters, damage/recovery and latency. Physical Windows/WAN remain in R09/R11. |
| R04 | **IN PROGRESS — full kit order gate passed (3162)** | Item and economy architecture | Exact-quantity batch alchemy and both-sided material trade, full-pouch/replay/offer revision/disconnect/save-failure, and real two-client durable receipts passed on exact server and launcher. All profile candidates now validated before persistence; permanent relic ownership protected. 3161 unifies workshop cost/yield previews, exact item quantities 1–20, material guidance, authority checks and durable requisition proof on all five recipes; existing v17 schema unchanged. 3162 adds the four complete chest/weapon/relic orders, nine baseline stat comparisons, exact whole-order costs and atomic safe refits; verified all four classes, both durable purchase and failed-write guards. Next unify broader item-template metadata, extend recipes and inventory categories without loosening ownership rules, and test wider inventory and economy. |
| R05 | Open | Living world and traversal | Natural routes across settlements and wilderness, travel landmarks, meaningful detours, resources, events and friend-compatible phases. |
| R06 | **IN PROGRESS — mixed-class story reward gate passed (3160)** | Group progression and social systems | Personal role proof and durable claim bonus, real queued support and guarded guardian proof fixture; same-class and legacy fallback. Next add richer connected cooperative objectives and wider voluntary social progression. |
| R07 | Open | Accessibility and graphics performance | Controls and readable HUD, frame time, memory, camera clearance, LOD/crowd measures and shutdown texture issues. |
| R08 | Blocked: graphical QA | Finish approved Lumenstone R3 integration | Inspect rendered ground contact at Westwind #17 and Lenswatch #1, crowd frame time, exact asset revision and normal harvesting. Do not publish staged art merely because headless logic passes. |
| R09 | Blocked: independent Windows play | Two homes, same realm | Two players independently join, travel, fight together, earn personal rewards, disconnect and resume without duplication. |
| R10 | Open | Authority reliability and measured scale | Load/soak, tick/bandwidth/memory, AOI, checkpoint recovery, replay rejection, privacy-preserving operations; raise capacity only with measured evidence. |
| R11 | Open | Steam readiness | Native clean install and patch, settings/input, hardware performance, recovery, store/package/licensing validation. |
| R12 | **Paused by owner** | Awakening audio | No investigation, edits, retests or reminders until owner reports Windows playback. Keep current behavior intact. |

The queue does not assert a release date or completion percentage. R01 and R02 have passed their tested headless acceptance gates; finish safe 3163 promotion, then extend R03 to regional encounters and latency; do not repeat completed role proof tests except as regressions. R04 has passed its atomic materials, workshop production and complete kit order gates; continue broader item/template work and measured R03 balance without repeating completed checks. R03–R07 and R10 can proceed independently of external hardware and art gates. R08–R09 and R11 are not excuses to stop other development.

## Release discipline

- Read the latest branch head and this checklist before choosing the next item.
- Use isolated saves; preserve existing v17 characters, invitations and the persistent realm. No extra branches, private releases, or new services as a substitute for the existing live channel.
- Implement, test, and promote proven compatible updates through the existing launcher and empty-safe realm workflow. Verify public readiness and exact release identity; do not advertise unshipped or untested features as live.
- For every finished slice, update the relevant checklist row and link its release record/evidence. Put detailed release notes in the evidence files rather than prepending another long report here.
- Do not claim native Windows, two-home WAN, graphical performance, Steam readiness, or MMO scale from headless/loopback tests.
- Keep prior release history available. The full historical roadmap through build 3150 is preserved byte-for-byte at [ROADMAP_HISTORY_THROUGH_3150.md](ROADMAP_HISTORY_THROUGH_3150.md); source restoration recipes and links are retained there.

## Latest shipped gameplay slices

| Build | Player-facing improvement |
|---|---|
| [3162](tests/evidence/3162-full-kit-orders.md) | Full-kit chest/weapon/relic comparison, tracking, atomic order and safe refit. |
| [3161](tests/evidence/3161-workshop-production.md) | Workshop production orders: exact 1–20 quantity, maximum feasible count, result and shortage preview, precise material tracking and actual requisition credit. |
| [3160](tests/evidence/3160-chapter-roles.md) | Different classes contribute to regional story pacts: real aid and guardian proof, personal durable extra rewards and visible receipts. |
| [3159](tests/evidence/3159-atomic-economy.md) | Exact quantity 1–20 tonic crafting, pouch-result previews, durable two-consent trade and whole-ledger validation. |
| [3158](tests/evidence/3158-dungeon-class-roles.md) | Dungeon class trials recognize real ally protection, interruption and healing; Heartwood and Tideglass party clears, persistent reward checks, and ally impact timing. |
| [3157](tests/evidence/3157-cooperative-interrupts.md) | Mage Spellbreak and Rogue Disrupt; deliberate exact-cast interruption, full cooperative trial victory, boss protection and shared cooldowns. |
| [3156](tests/evidence/3156-chapter-trail.md) | Chapter Trail: personal matched-kit goals, bounded recipe material receipts, next-chapter continuity, mixed-progress reconnect, real kit crafting. |
| [3155](tests/evidence/3155-focused-party-aid.md) | F2 Focus + F7: Warrior protects a selected ally; Cleric heals that ally through the shared authoritative cooldown. |
| [3154](tests/evidence/3154-combat-focus.md) | Class combat choices, danger from unselected enemies, settlement cover matching. |
| [3153](tests/evidence/3153-party-story-journeys.md) | Party Story Journeys and independently confirmed regional rendezvous. |
| [3152](tests/evidence/3152-first-journey.md) | Fresh hero quest, earned equipment and second-settlement guidance; trade-trail reversals fixed. |
| [3151](tests/evidence/3151-forgebound-expeditions.md) | Parties pursue personal matched-kit goals through linked two-phase expeditions. |
| [3150](tests/evidence/3150-local-route-guidance.md) | Nearby objective guidance follows collision-aware local turns. |
| [3149](tests/evidence/3149-regional-story-mentoring.md) | Veterans can mentor learners in a shared story pact. |
| [3148](tests/evidence/3148-regional-charm-attunement.md) | Owned charms gain ranks through personal story claims. |
| [3147](tests/evidence/3147-regional-story-pact.md) | Regional story parties earn personal completion and bonus receipts. |
| [3146](tests/evidence/3146-party-quest-plans.md) | Share and voluntarily follow selected personal quest plans. |
| [3145](tests/evidence/3145-party-support.md) | Follow and selectively rescue the chosen party member. |
| [3144](tests/evidence/3144-full-kit.md) | Track the full earned equipment kit and costs. |
| [3143](tests/evidence/3143-combat-flow.md) | Hold basic attacks; buffer a deliberate near-ready signature. |
