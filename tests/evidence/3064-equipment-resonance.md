# 0.30.64 — advanced equipment resonances

## Player flow

Open **I / B → Loadout sets**. Select a set to see all three component
requirements, specialization rank, remaining total Aether and Sunresin,
and the forge/equip buttons for chest, main hand and relic. Each active
combination adds an original visible clasp around the existing chest
emblem, in the world and inventory character preview. Use **K** to train
mastery while safe; press **Shift** through an actual warning and then
**1** on that same foe to trigger the technique once.

| Resonance | Matched set | Relic | Required trained rank 2 | Effect on accepted counter |
|---|---|---|---|---|
| Amberwake Ward | Sunward Vanguard | Lumen Bulwark | Evasion mastery | Restores up to 12 personal HP |
| Dawnroot Renewal | Sunward Renewal | Heartroot Charm | Signature mastery | Refunds up to 1.25s of shared sustain/tonic cooldown |
| Veilthorn Pursuit | Stormthread Pursuit | Stormglass Prism | Evasion mastery | Refunds up to 0.45s of dodge cooldown |
| Stormglass Verdict | Stormthread Conduit | Stormglass Prism | Weapon mastery | +30% basic counter damage instead of +20% |

Minimum mastery level 3 (300 XP, with two training points invested in
that mastery). Existing Wayfarer and Prism gates, costs, ownership and
safe swapping rules are unchanged. Both regional champions are optional
repeatable sources of Aether/XP/salvage; they are not exclusive unlocks
or additional durable items. Ordinary hits, wrong targets, expired
dodge windows and non-damaging attempts do not trigger a technique.
Resonance does not change collision, reach, attack geometry, contribution
credit, or create a new healing action. Only one technique can be active.
When gear is stowed or swapped, the clasp and technique change with it.

No new saved field or separate item purchase. The actual v14 ownership,
equipment selections and trained ranks determine resonance. Prior 3063
authorities keep the same records but do not activate the techniques.
A new optional bounded capability packet enables effects and visual state
for updated clients; old clients keep the +20% counter.

## Isolated verification

- Exact exported Windows-format data: all four classes and resonances,
  same-foe actual dodge and basic action, exact damage/heal/cooldown deltas,
  no double refund, mismatched or unowned gear, missing rank or capability,
  old client exact 20% counter, bounded wire packets, full craft plan and
  actual clasp attachment for five races x four classes. Layout measurement
  verifies button and long resonance text fit four viewport sizes.
- Supervised native TLS exact 3063 → 3064 → cold 3064 → 3063 recovery →
  3064 forward. Aster initially lacked the required mastery rank and relic.
  K/1 trained rank two, inventory set planner exposed the missing 3 Aether
  relic, actual forge button spent exactly 3 Aether, and accepted roster
  and both world/inventory model displayed the clasp. Both players walked
  to a real shared hunt, dodged the actual warning, and performed a basic:
  Aster 43.8 HP vs expected 43.787 (+30%); prior Rook 38.3 vs expected 38.253
  (+20%). Cold and forward active resonance returned; recovery suppressed
  it while preserving learned rank and owned/equipped relic. Rook earned
  new resin during recovery. Exact independent ledger profiles and no fog
  rewind on every phase. No live account data used.
- Full exact campaign and realm regression passed, including existing
  counter, matched gear, both regional champions, courier routes and F8
  field report. 3063 launcher installed/verified/repaired candidate and
  refused malformed manifests and corrupt parts.
- Candidate/recovery Worker fixtures, all 22 private native chunks
  verified byte-for-byte. Worker v47 staged; identical runtime, exports,
  bindings and handlers, and all seven source modules read back exactly.
- Native TLS proves normal Linux release process. Pre-existing standalone
  native --authority-self-test diagnostic historically segfaults (3063,
  3062 and 3044); it is not the supervised server launch. Graphical
  screenshots, native Windows runtime, and two external networks remain
  unverified. Three refund/heal variants have model tests, not separate
  full TLS fights; Stormglass Verdict has the actual mixed-client fight.

## Hosted release verification

- Fresh empty build 3063 observation: 2026-12-20T04:38:51.973Z.
- Exact Worker 47 172d98cb-fcd8-4aec-9661-6ed78efc61f2 activated 100% under deployment
  37760a55-f99d-4023-9d76-e6aa4526f7c3 at 2026-12-20T04:39:01.496635Z.
- Same instance restarted 2026-12-20T04:39:53.031Z and actual native build 3064
  reported ready 2026-12-20T04:39:57.145Z. Two private pre-upgrade archives,
  public health HTTP 200 ready; target-bound promotion intent closed
  2026-12-20T04:40:43.736Z. No new resource or billing/lifecycle change.
- Release files advanced only after native readiness; exact 3063
  recovery pins and immutable artifacts preserved. Debug authority-only
  self-test passed alongside the native supervised TLS test.
