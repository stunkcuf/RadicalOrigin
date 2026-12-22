# 3151 ForgeBound Expeditions

Based on the exact recovered 3150 gameplay baseline `03a52b7955f8015d3a4a960d1af454f094c0f2b7`. Build 3151 adds a cooperative equipment-advancement goal without new art or a persistence migration.

## Player-facing slice

- A party leader selects ForgeBound Heartwood or Tideglass through the existing F3 expedition panel.
- Each of 2–4 members voluntarily selects one of four existing matched equipment kits and must be missing at least one part when readying.
- Members physically assemble in the region, earn their own normal victory credit, survive, and prove complementary linked attacks in both encounter phases.
- Eligible members atomically receive a bounded personal reward of up to 2 Aether, 1 Sunresin and 60 XP. Normal event, party and linked rewards remain independent.
- No shared loot, automatic crafting/equipping, teleport, new visual asset, new ledger field or storage schema. Multiple eligible parties can complete independently in the same event.

## Verification

- Focused source QA passed kit eligibility, bounded packets, two-phase link proof, personal materials, invalid/partial claim rollback, replay denial, independent concurrent parties and cold resume.
- Existing authority-only regression passed. Its harness explicitly excludes camera, UI, audio and campaign-media state.
- Exact dedicated pack passed the authority suite. A reconstructed cumulative graphical QA pack passed the focused test.
- Exact 3150 base plus 3151 overlay reported build 3151 and resolved the ForgeBound capability. The exact launcher bridge verified its embedded overlay and mounted it over the existing cumulative game.
- Dedicated pack: 4,740,968 bytes, SHA-256 `dcf24f1082f45cb8520f779a34c455a8c345d66b4c8b036b93cd1e2dbd0f2a4e`. All 73 immutable 65,536-byte R2 parts reassembled byte-for-byte.
- Reconstructed native executable: 80,568,956 bytes, SHA-256 `0cec6e62302e16fd7b69e2e14587f5bf556855efb2abd323953a0ffbb99f8bec`; original 51-part boot prefix retained and verified.
- No v17 field changed, so the existing 3150 authority remains schema-compatible recovery. No downlevel ledger authority is permitted.

## Live release

Empty-safe promotion followed a fresh build-3150 ready/unoccupied heartbeat and target-specific short-lived intent. Actual private heartbeat then reported build 3151, ready and unoccupied at `1797975411994`; the promotion marker was deleted and independently confirmed absent. Public `/health` returned HTTP 200 `ready` at 13:38 Pacific.

Worker version `1b411ce6-460e-4248-af02-b8fb6ec9b762`; deployment `a1476989-2bd7-4e90-812e-567f2b3982b6`. All eight existing bindings and the established realm identity were inherited. No new service, access-policy change, spend, wipe, ZIP or side branch.

## Review and open proof

The owner-only review portal contained 209 current decisions: 176 approved and 33 disapproved, with no pending rows. All 42 previously shipped approved handoffs are unchanged. Lumenstone R3 remains staged and unshipped behind graphical ground-contact and crowd gates.

Awakening audio was not investigated, changed, retested or used as a release gate. This release makes no physical Windows sound claim. Fresh graphical screenshots are unavailable in the headless environment; no concept art is substituted.

Still unverified: physical Windows graphics/performance, two independent homes using Windows clients and reconnecting, Steam packaging, representative crowd profiling and measured MMO scale.
