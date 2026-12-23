# Radical Origins / Eldryth — Development roadmap

**Current live launcher: 0.31.69 (3169) · Dedicated realm: 0.31.69 (3169)** · December 22, 2026
[Latest release evidence](tests/evidence/3169-workshop-catalog.md) · [Release record](updates/candidates/3169.json) · [Complete prior roadmap and release history](ROADMAP_HISTORY_THROUGH_3150.md) · [Approved asset implementation tracker](docs/implementation.md)

This is the active development checklist, not a release log. Work down the priority queue. Art creation and internal revision-specific review are delegated; integrate exact game-ready handoffs only after applicable technical, fidelity and rendered QA. Retain historical design decisions as archive. A feature is not done just because it has been designed, coded, or tested in isolation.

## Latest owner feedback — December 22, 2026

Trailer narration works on the owner's installation. Keep this functioning; do not restart audio investigation. The first quest is confusing: running around collecting without explaining why or where to go. **Reopen R02 as the highest priority** despite previous headless walkthroughs. Next deliver an understandable first-session quest chain with a clear named contact, purpose, one actionable step at a time, directional path/marker, interaction instruction, progress and explicit completion/next objective. The next major quality priority is weapons/characters and combat actions: real equipped model/hand attachment, distinct weapon-driven stance, basic/signature attacks, effects/pickup/interaction and readable combat responses. Preserve the established visual identity and exact handoffs; use original, internally reviewed improvements, never substitute unverified artwork. Prove visual changes in running gameplay with screenshots and real interaction tests; headless success alone does not establish visual quality.

## What is in the playable test game

| Area | Current verified baseline | Remaining gap |
|---|---|---|
| Shared world | Existing launcher, secure dedicated realm, v17 persistence, isolated multiplayer and cold recovery | Independent Windows connections; reliability and measured population scale |
| Exploration | First Journey guides a fresh hero through Tidewatch, first earned equipment and a second settlement; fog, seven regional stories, local collision-aware objective turns and repaired trade-trail graph | 3165 shipped clearer quest purpose, one-step guidance, confirmed receipts; physical newcomer and rendered gameplay playtest pending; more seamless landmark-led travel and exploration |
| Combat | Class kits, held strikes, cooldown buffering, telegraphed encounters, earned mastery; 3154 combat readouts and danger/cover guidance; 3155 targeted Warrior ally guard and Cleric mend; 3157 Mage Spellbreak and Rogue Disrupt; 3158 actual party protection and interrupt class-trial credit, ally danger timing | 3164 cumulative: locked phase health, regional cooperative guardian credit; 3165 first equipped weapon geometry and action-pose pass; rendered all-rig fit, weapon effects, latency and accessibility pending |
| Equipment | Crafted chest/weapon pairing, relics, full-kit tracking, charms with personal chapter attunement; 3156 story-linked personal recipe goals and earned materials; 3159 exact-quantity tonic crafting, local trade-result preview and whole-ledger persistence validation; 3161 exact quantities for all five workshop recipes, shortages, result capacity and requisition credit; 3162 full-kit chest/weapon/relic order, nine baseline comparisons, exact deficits, atomic craft and free refit; 3166 permanent Riverstride + Wayfinder Compass trail kit, three-memory mastery, trackable zero-stock materials | 3169 canonical four-resource catalog and eight workshop conversions; next general item slots, broader gathered materials and horizontal progression |
| Co-op | Parties, plans, selective rescue, story pacts, mentoring, ForgeBound equipment expeditions and leader-planned cross-region Story Journeys (3153), focused ally support (3155), Chapter Trail kit advancement (3156), mixed-class contribution and personal role rewards (3160), seven-chapter cooperative campaign finale at Sanctum Prime (3167) with individually saved Core Access and independent decisions | Broader multi-region adventure variety, full campaign and physical multiplayer validation |
| World assets | 42 available approved handoffs published and retested | Approved Lumenstone R3 staged; exact incoming handoffs need implementation and QA |
| Release | Existing integrity-checked Windows launcher channel; isolated native authority tests | Physical Windows hardware, graphical profiling, Steam, external WAN and scale evidence |

## Active work queue (highest priority first)

| ID | Status | Roadmap item | Acceptance gate |
|---|---|---|---|
| R02 | **3165 SHIPPED — owner playtest/rendered verification remains highest priority** | First-hour adventure and onboarding | 3165 named contact, story purpose, one actionable objective, directional guidance, progress, confirmed receipts, reward controls and next journey step shipped; actual first-session authoritative movement 47/47 in source, native and bridge. R02 remains open until tested on rendered client by a newcomer and screenshots confirm readable layout. |
| R03 | **IN PROGRESS — 3165 first weapon presentation pass shipped** | Combat and class depth | 3163 steady-expedition phase health cumulative in 3164; regional guardian full participating credit 88/98→98/98, spectator exclusion, 42 additional delayed-dodge dungeon cases, 144 phase health, 146 real cooperative dungeon checks. 3165 four existing approved weapon meshes get choice-specific silhouette, preserved grip and material, class/choice action poses, sustain and evade. 279 checks across four weapons and one actual rig, plus 50/50 combat focus regression. Next render all five races and weapon fit/poses in gameplay; check clipping, hit-timed effects and refine weapon/character silhouettes and combat readability. Do not label existing stat-only differences a finished weapon system. Actual Windows/WAN remains open. |
| R01 | **Shipped / headless gate passed (3156)** | Connected regional story and cooperative equipment advancement | ForgeBound (3151), Party Story Journeys (3153), focused ally aid (3155) and Chapter Trail (3156) shipped. Two actual regional chapters with guardian combat, mixed-progress reconnect/mentor eligibility, personal material receipts, commission prerequisites and crafted matched sets passed on the exact compiled authority. Two independently connected local clients confirmed goals and claimed/ tracked recipes. Physical Windows/WAN and full-campaign coverage remain in R09/R11. |
| R04 | **IN PROGRESS — earned exploration kit (3166)** | Item and economy architecture | Exact-quantity batch alchemy and both-sided material trade, full-pouch/replay/offer revision/disconnect/save-failure, and real two-client durable receipts passed on exact server and launcher. All profile candidates now validated before persistence; permanent relic ownership protected. 3161 unifies workshop cost/yield previews, exact item quantities 1–20, material guidance, authority checks and durable requisition proof on all five recipes; existing v17 schema unchanged. 3162 adds the four complete chest/weapon/relic orders, nine baseline stat comparisons, exact whole-order costs and atomic safe refits; verified all four classes, both durable purchase and failed-write guards. 3166 grants a personal 2/3 material yield for distinct earned boots, compass and three claimed memories; existing plant depletion, pouch limits and v17 persistence intact. Material templates now visible at zero stock, with exact known source tracking. 821/821 focused, 327/327 workshop and 208/208 full kit assertions in source and exact packs. 3168 adds a personal multi-expedition armguard kit: three distinct victories, rank 2 at three each, Sunward dodge or Stormthread counter specialization, and next-region tracking. 3169 introduces canonical four-resource source/use/limit metadata (including zero-stock Aether), producer-directed recipes, two-page workshop, three earned lossy conversions with exact quantity, material/capacity tracking and atomic v17 exchange. 865/865 source/native/embedded bridge and 327 legacy workshop checks; no new persistent fields. Next broader equipment-slot and material templates, rendered and independent Windows play remain open. |
| R05 | Open | Living world and traversal | Natural routes across settlements and wilderness, travel landmarks, meaningful detours, resources, events and friend-compatible phases. |
| R06 | **IN PROGRESS — mixed-class story reward gate passed (3160)** | Group progression and social systems | Personal role proof and durable claim bonus, real queued support and guarded guardian proof fixture; same-class and legacy fallback. 3167 adds a full cooperative campaign finale, unanimous modern consent after six personal seals, real Warden contribution and individually durable Core Access/role rewards; final decisions remain personal. Next broaden cross-region adventure objectives and voluntary social progression. |
| R07 | **OWNER PRIORITY — visual quality and combat readability** | Accessibility and graphics performance | Verify approved player models, held weapons, animation transitions and enemy-versus-player readability in the running client; then controls/HUD, frame time, memory, camera clearance, LOD/crowd and shutdown issues. Require rendered proof, not headless-only. |
| R08 | Blocked: graphical QA | Finish approved Lumenstone R3 integration | Inspect rendered ground contact at Westwind #17 and Lenswatch #1, crowd frame time, exact asset revision and normal harvesting. Do not publish staged art merely because headless logic passes. |
| R09 | Blocked: independent Windows play | Two homes, same realm | Two players independently join, travel, fight together, earn personal rewards, disconnect and resume without duplication. |
| R10 | Open | Authority reliability and measured scale | Load/soak, tick/bandwidth/memory, AOI, checkpoint recovery, replay rejection, privacy-preserving operations; raise capacity only with measured evidence. |
| R11 | Open | Steam readiness | Native clean install and patch, settings/input, hardware performance, recovery, store/package/licensing validation. |
| R12 | **Owner confirmed working; closed** | Awakening audio | Owner reports trailer sound now works. Keep current behavior; no new edits or investigation unless a new problem is reported. |

The queue does not assert a release date or completion percentage. Prioritize reopened R02 and R03/R07 weapon, character and action quality next; do not repeat completed combat balance, role or kit work except regressions. R01 is headless-tested; R04 broader item templates and R05/R06 world/co-op work remain open after the owner-experience fixes. R08–R09 and R11 are not excuses to stop other development.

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
| [3169](tests/evidence/3169-workshop-catalog.md) | Four-resource catalog, source and producer guidance, three earned conversions: resin allotment, tonic reclamation and herbal assay. |
| [3168](tests/evidence/3168-expedition-kit.md) | Expedition kit: three distinct personal clears, two earned ranks and matching Sunward/Stormthread combat bonuses. |
| [3167](tests/evidence/3167-sanctum-pact.md) | The Last Command: seventh chapter rendezvous, consent, personal keys and Warden credit, saved cooperative Core Access rewards and independent endings. |
| [3166](tests/evidence/3166-wayfarer-trail-kit.md) | Riverstride and Wayfinder Compass become a real field kit; personal chapter mastery and trackable material sources. |
| [3165](tests/evidence/3165-onboarding-weapon-presentation.md) | Clear First Journey tasks and initial equipped weapon pose and geometry variations. |
| [3164](tests/evidence/3164-regional-combat-balance.md) | Cumulative Steady Expeditions and regional guardian balance, complete contributor credit, consistent scaled guard interruptions. |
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

