# Build 3154 — Combat Focus

**R03 first independent slice, on launcher 0.31.54; shared dedicated realm remains the existing 0.31.53.** No save, reward, damage, cooldown, class balance, RPC or server deployment change. Existing 3153 party journey and 3152 personal journey retained. Owner's Awakening audio pause respected; no new art.

## Player-facing changes
- Target card now shows separate basic, signature and alternate readiness / extra reach (+ distance) / cover. It reads authoritative cooldowns; 2 and 6 share one clock. Warrior area versus guard, Mage area versus long-reach Lance, Rogue strict above-60% opener and below-40% execute thresholds, Cleric nearby injured living heroes and untargeted healing. Cleric Pulse no longer presented like an enemy-range spell. The displayed hint is a choice, not an automatic cast, damage guarantee or targeting change.
- A dangerous acknowledged cast from any visible foe can override the selected foe's nonurgent readout. The earliest inside-footprint impact wins; ties stable by foe ID; dead, completed and stale casts omitted. A danger warning appears even without a selected target. No prediction of invulnerability, damage or outcome.
- Client cover guidance and held-input eligibility now mirror the existing 3153 authority's landmark and settlement footprint checks. Existing authority remains final arbiter; older authorities retain prior support rules.

## Verification
- 50/50 source checks and 50/50 against the exact compiled gameplay overlay mounted through the actual launcher bridge. Text width at 800×600, 960×540, 1920×1080; role choices, strict boundaries, support radius, shared cooldown, stale snapshot handling, unselected cast ordering, landmark and settlement cover, real authority damage and shared cooldown rejection in isolated fixture simulation. No physical Windows graphics or input validation.
- Exact compiled overlay regression: 674/674 class discipline assertions (all 12 paths and 4 rank states), 95/95 party story journey, 30/30 First Journey (including actual in-process movement to second town, 9019 ticks), 84/84 graph-only modern and legacy settlement directions. These are local/headless, not WAN or scale claims. No production save touched.
- Bridge 604252 bytes, SHA-256 `af32de16d1ff43c959fe9a09d7f8c7d7104b366222119bf349560353fad01138`; cumulative compiled embedded flow 595580 bytes, SHA-256 `e153954d8ac27cef96099b97e187b0dc29f6965be3c42c8dc58079a0a0507154`. Six existing art pack pins exactly unchanged. 
- To reproduce: apply the linked patch to exact 3153 source. Run test with isolated XDG_DATA_HOME containing combatfocus-qa- and `godot --headless --path game --script res://tests/combat_focus_qa.gd -- --isolated-local-qa`. For compiled verification use the pack probe in tests/release3154 with bridge, reconstructed 3150 graphical baseline used by previous releases, and the test script; prior 3153 cumulative gameplay is replaced by the new cumulative flow.

R03 remains in progress: this is readability and combat choice, not new balance, damage, cooperative boss mechanics or physical Windows validation.
