# Radical Origins / Eldryth — Development roadmap

**Current live launcher: 0.31.57 (3157) · Dedicated realm: 0.31.57 (3157)** · December 22, 2026  
[Latest release evidence](tests/evidence/3157-cooperative-interrupts.md) · [Release record](updates/candidates/3157.json) · [Complete prior roadmap and release history](ROADMAP_HISTORY_THROUGH_3150.md) · [Approved asset implementation tracker](docs/implementation.md)

This is the active development checklist, not a release log. Work down the priority queue. Keep approved art production in Design Review; integrate exact game-ready handoffs when available and verified. A feature is not done just because it has been designed, coded, or tested in isolation.

## What is in the playable test game

| Area | Current verified baseline | Remaining gap |
|---|---|---|
| Shared world | Existing launcher, secure dedicated realm, v17 persistence, isolated multiplayer and cold recovery | Independent Windows connections; reliability and measured population scale |
| Exploration | First Journey guides a fresh hero through Tidewatch, first earned equipment and a second settlement; fog, seven regional stories, local collision-aware objective turns and repaired trade-trail graph | Physical newcomer play; more seamless landmark-led travel and exploration |
| Combat | Class kits, held strikes, cooldown buffering, telegraphed encounters, earned mastery; 3154 combat readouts and danger/cover guidance; 3155 targeted Warrior ally guard and Cleric mend; 3157 Mage Spellbreak and Rogue Disrupt | More differentiated roles, balanced encounters, latency and accessibility |
| Equipment | Crafted chest/weapon pairing, relics, full-kit tracking, charms with personal chapter attunement; 3156 story-linked personal recipe goals and earned materials | Deeper item architecture and horizontal progression |
| Co-op | Parties, plans, selective rescue, story pacts, mentoring, ForgeBound equipment expeditions and leader-planned cross-region Story Journeys (3153), focused ally support (3155), Chapter Trail kit advancement (3156) | Broader multi-region adventure variety, full campaign and physical multiplayer validation |
| World assets | 42 available approved handoffs published and retested | Approved Lumenstone R3 staged; exact incoming handoffs need implementation and QA |
| Release | Existing integrity-checked Windows launcher channel; isolated native authority tests | Physical Windows hardware, graphical profiling, Steam, external WAN and scale evidence |

## Active work queue (highest priority first)

| ID | Status | Roadmap item | Acceptance gate |
|---|---|---|---|
| R01 | **Shipped / headless gate passed (3156)** | Connected regional story and cooperative equipment advancement | ForgeBound (3151), Party Story Journeys (3153), focused ally aid (3155) and Chapter Trail (3156) shipped. Two actual regional chapters with guardian combat, mixed-progress reconnect/mentor eligibility, personal material receipts, commission prerequisites and crafted matched sets passed on the exact compiled authority. Two independently connected local clients confirmed goals and claimed/ tracked recipes. Physical Windows/WAN and full-campaign coverage remain in R09/R11. |
| R02 | **Shipped / headless gate passed (3152)** | First-hour adventure | Fresh test hero completed Tidewatch, forged a relic and walked to a second settlement using personal guidance; source and exact packaged checks passed. Physical Windows newcomer play remains open. |
| R03 | **IN PROGRESS — full cooperative trial gate passed (3157)** | Combat and class depth | All four class utilities: Interpose, Mend, Spellbreak and Disrupt. Real three-wave simulated party completed alignment, boss shield, two interruptions and eleven dodges with four survivors; real local TLS clients verified exact cast cancellation. Next measure broader encounter balance and all classes through regional/dungeon combat, including physical Windows and latency. |
| R04 | Open | Item and economy architecture | Validated templates and item ownership, slots and comparisons; atomic crafting/trade, full-bag/replay/reconnect tests; no data loss or duplication. |
| R05 | Open | Living world and traversal | Natural routes across settlements and wilderness, travel landmarks, meaningful detours, resources, events and friend-compatible phases. |
| R06 | Open | Group progression and social systems | Connected cooperative encounters, role utility, personal credit/loot; expand party and guild/social capabilities with secure permissions. |
| R07 | Open | Accessibility and graphics performance | Controls and readable HUD, frame time, memory, camera clearance, LOD/crowd measures and shutdown texture issues. |
| R08 | Blocked: graphical QA | Finish approved Lumenstone R3 integration | Inspect rendered ground contact at Westwind #17 and Lenswatch #1, crowd frame time, exact asset revision and normal harvesting. Do not publish staged art merely because headless logic passes. |
| R09 | Blocked: independent Windows play | Two homes, same realm | Two players independently join, travel, fight together, earn personal rewards, disconnect and resume without duplication. |
| R10 | Open | Authority reliability and measured scale | Load/soak, tick/bandwidth/memory, AOI, checkpoint recovery, replay rejection, privacy-preserving operations; raise capacity only with measured evidence. |
| R11 | Open | Steam readiness | Native clean install and patch, settings/input, hardware performance, recovery, store/package/licensing validation. |
| R12 | **Paused by owner** | Awakening audio | No investigation, edits, retests or reminders until owner reports Windows playback. Keep current behavior intact. |

The queue does not assert a release date or completion percentage. R01 and R02 have passed their tested headless acceptance gates; proceed to R03 cooperative encounter role and timing validation. R03–R07 and R10 can proceed independently of external hardware and art gates. R08–R09 and R11 are not excuses to stop other development.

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
