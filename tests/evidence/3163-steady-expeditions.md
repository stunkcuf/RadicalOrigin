# 3163 — Steady Expedition Encounters (tested candidate; live remains 3162)

**December 22, 2026 · 0.31.63 · promotion held for active players.** The existing Windows launcher and dedicated Eldryth realm remain 0.31.62. No changes to invitations, container identity, saves, ledger schema, arts, access policy or billing.

## Playable milestone

- Heartwood Warden and Tideglass Engineer count living, travel-unlocked combatants physically outside camp when the two respective phases begin. Camp spectators and downed heroes no longer inflate HP. Health stays locked through the phase, including veteran reinforcements; joining/leaving cannot stretch or shrink a wounded enemy's HP. The next phase counts the current combatants again.
- Group HP scales at 1.0 / 1.6 / 2.2 / 2.8 for one through four+ active combatants, replacing 1.0 / 1.32 / 1.64 / 1.96. Solo HP, damage, personal class trial conditions, reward amounts and v17 ledger are unchanged. Existing trial HUD shows the locked multiplier from the authoritative foe health and tells players to gather outside camp.
- Four-person fights provide more room for meaningful teamwork, but remain faster than solos in the controlled fixtures. These values are an initial balance choice, not a claim about human play or all equipment tiers.

## Verification

609/609 assertions on **each** exact prior 3162 native baseline, new source, new exact compiled native, and exact candidate bridge's verified embedded flow mounted on the byte-verified 3162 native base. 34 encounter scenarios including novice partial dodge, four classes solo, two duos, trio, four classes, and a genuine distinct idle camp resident. Actual movement/queued combat, guide starts, both phases, Tideglass valves, durable v17 personal reward transaction, cold profile reload, no duplicate payment, all participant survival. The idle observer receives no reward. Starts at existing guides in isolated fixtures, not physically walked journeys.

| Controlled clear (simulation seconds) | 3162 | 3163 |
|---|---:|---:|
| Heartwood solo Warrior | 15.35 | 15.35 |
| Heartwood solo Warrior + idle observer | 18.40 | 15.35 |
| Heartwood 4 classes | 8.10 | 11.05 |
| Tideglass solo Warrior | 19.45 | 19.45 |
| Tideglass solo Warrior + idle observer | 23.55 | 19.45 |
| Tideglass 4 classes | 9.80 | 12.95 |

All eight ordinary solo scenarios had identical timing. Novice four-class Tideglass candidate took 67.2 total HP damage, recovered 15, had minimum hero health fraction 0.78, and finished alive. Controlled, fixed-step simulation time is not real Windows frame time or human clear speed.

- 144/144 phase health checks on source, exact native and mounted exact bridge: safe/downed/travel exclusion, real hits before/after join, leave, rejoin, next-phase and veteran scaling, valve path, empty reset, compatible existing snapshot and HUD interpretation.
- 146/146 cooperative dungeon checks on source, exact native and bridge: deliberate coordination to preserve Mage proof on each phase; actual Heartwood and Tideglass mixed-class play and durable Mage/Warrior receipts. Ordinary randomized/fast parties are not assumed to earn every optional role proof. The stricter coordination in the QA controller is not a game rule.
- Full kit orders 208/208, workshop production 327/327, economy 120/120, Chapter Trail 108/108 on compiled authority and mounted exact bridge. Expected injected failure messages in negative tests.
- Actual four-hero dungeon-earned v17 fixture opened with exact 3163 Linux native, previous 3162 compatible native, then 3163 again: all three supervised checkpoint startup and TLS WebSocket upgrade passed; ledger bytes unchanged. One close-time mbedTLS log after successful handshake. No live rollback.
- 74/74 immutable authenticated R2 chunks verified byte-for-byte. Native rebuilt twice with 403/408 entries preserved exactly and only five changed compiled scripts. Six existing full graphic pack pins unchanged. Native Linux and Windows-targeted exported data tested headlessly, not Windows hardware; fresh screenshot unavailable, two-home WAN, GPU/crowd/frame-time, Steam and MMO scale unverified.

## Source continuity and release gate

[Exact candidate](../../updates/candidates/3163.json) · [Source chain](../release3163/source-chain.json) · [Restore script](../release3163/restore_code.py). 35 hash-verified patches replay from retained 3128 archive; all eight changed files matched. Raw art recovery still incomplete: 31 exact approved GLBs recovered, 42 unresolved from pruned checkout. Exact existing shipped binary art retained; no substitute introduced. Review portal all 211 records checked (178 approvals, 33 disapprovals; two additional approval records); no new complete final handoff shipped. Lumenstone R3 remains at graphical QA.

The complete candidate Worker version 107, `959e401d-46b5-48d8-b8d5-1bb9f4937f68`, has seven exact modules independently verified against the prior branch's unchanged modules and the new build pin; existing runtime export, container configuration and all eight inherited bindings match. An initial unactivated version 106 was rejected during readback because truncated content and incomplete runtime metadata were detected. It was never deployed and must not be used. Exact bridge and flow stored in the existing branch's release evidence solely for safe promotion/source continuity, not manual installation. 3162 remains live with public HTTP 200 ready and fresh private occupied heartbeat; no promotion marker set or service interruption. Do not restart or attempt to drain connected players. On next empty, fresh readiness check, confirm current HEAD and no concurrent marker, set only the target-pinned promotion intent, deploy 107 to same Worker, verify actual native 3163 with fresh heartbeat, clear exact owned marker, atomically publish matching channel and official build/bridge/flow files on same branch. If occupied/unknown, continue waiting without interrupting play.

Next: regional encounter balance and cooperative story objectives; broader item templates/slots and horizontal progression; remaining exact approved art handoffs after graphics QA.
