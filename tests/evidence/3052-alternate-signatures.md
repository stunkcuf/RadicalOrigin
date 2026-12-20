# 0.30.52 — alternative signatures: verified candidate

The first alternate-signature candidate was **rejected before deployment**: raw action 6 already meant a legacy relic operation. A real TLS test exposed this, so the corrected candidate reserves 370272, checks for collisions, and uses a disjoint signed targeted code. No service, active channel or player record was changed by the rejected attempt.

## Design
A new key 6 / clickable slot is gated on native build 3052. Key 2 and 6 share one signature cooldown, adjusted by already-owned mastery; no new progression fields, resources or migration. Warrior Bulwark: 32 single target damage and 1.2s guard. Mage Astral Lance: 68 focused damage and 13.2m reach. Rogue Opening Cut: 58 damage above 60% enemy HP, otherwise 34. Cleric Radiant Pulse: up to 62 healing to injured living allies within 7.5m, no damage or revive. Damage uses existing modifiers, healing does not. Targeted intents honor reach and cover, refuse stale/invalid targets and never choose another one silently. Older clients keep the existing animation action 2 and may still use all legacy relic actions; the new hotbar and private receipt identify the alternative.

## Exact verification
- Exported Windows pack: 7332116 bytes, SHA-256 `e2242463015175c1923b393448b6d8fd9a7e18678d452a2978750b218bd54cb3`.
- Embedded Linux tail: 7332120 bytes, SHA-256 `c280809f2d96cab4b77db14df625ffaf7e6a1cc0555706ec38e08c8e742e7d79`, exact reconstructed executable SHA-256 `46e58337f723c883e5d07147313e7615ebcdbbec7fc0fc498bc7de63b84d2876`.
- Full exact self-test passed. Exact alternate QA passed 72 actual casts (3 authorities × 4 classes × 3 equipped variations × 2 HP cases), cooldown in both orderings, actual guard absorption, constrained healing, protected camps, explicit target, distance, cover, stale target, travel, downed, replay, action-ID separation, readable receipt and six-slot bounds. Existing weapon-choice and combat-balance suites passed. Older targeting test corrected to honor existing pursuit interval; passes on both 3051 and 3052.
- Supervised TLS: exact 3051 → 3052 → 3052 cold → 3051 recovery → 3052 forward. Two pre-existing v14 identities retained every ledger field, existing XP/rank, weapon ownership and selected variety, armor and fog. 3051 client on 3052 works. On 3052 client, actual key 6 produced safe-area denial; actual selected-target click dealt 82.2528 nominal / 82.3 receipt damage to the selected foe, then 2 yielded COOLDOWN. The recovery host earned a new Sunresin for each hero; both retained it after forward update. No live characters were used.
- Existing build-3051 launcher exact test installed 3052 from isolated channel, guarded corrupt and partial packs, offline and mismatched publisher, cache repair and offline launch.
- Local Worker fixture on exact candidate and prior 3051 recovery passed guarded idle promotion. All 11 corrected candidate chunks and 11 previous recovery chunks privately byte-verified; Worker 33 `d80558d3-2862-4a3b-a1c1-1f1c038b5a39` staged with exact seven modules, same eight bindings, handler and runtime configuration; deployment not changed at staging.
- Compatible recovery: **exact existing 3051 Worker 32 ef02cdcb-4ce6-4246-b57e-ca7c5791c215**. No v13 downgrade or snapshot rewind.
- Limit: no simultaneous two-home native Windows test, no graphical screenshots in this headless environment, and the alternate uses existing signature animation. This is playable-development evidence, not Steam certification or MMO-scale proof.


## Live promotion
- Native 3052 ready 2026-12-20T01:44:59.000Z; same named instance 1a2ed7318d4b9cb6bbbf2ac6544f2092063be29c4e7bbf0165559185078a5ea1, deployment 561a5da6-1d55-4753-af49-73a5ef705bd0, Worker 33 d80558d3-2862-4a3b-a1c1-1f1c038b5a39.
- Confirmed fresh prior occupancy empty before short-lived target-specific guard; two independent archive metadata entries under the corrected pack hash, same instance start 2026-12-20T01:44:53.559Z, native/public readiness, closed marker 2026-12-20T01:45:43.862Z. No player profiles inspected; no forced stop or inactivity scale-down.
- Exact channel, launcher fallback and native pin verified together after readiness. Existing 3051 Worker 32 remains v14-compatible recovery.
