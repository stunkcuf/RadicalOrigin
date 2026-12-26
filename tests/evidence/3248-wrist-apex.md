# 3248 — Wrist Apex Mastery

## Exact candidate from build 3247
- Two independently earned Rank IV wrist modules using existing lifetime personal v17 receipts. Grove Lens: existing Rank III (3 commissions, Riverstride and completed Echo Atlas) plus 5 personal Lumen commissions, 2 Heartwood and 1 Tideglass. Sentinel Matrix: existing Rank III (3 Ashglass, 1 Heartwood and 1 Tideglass) plus 5 Ashglass, 3 Heartwood, 3 Tideglass, 3 Lumen commissions.
- Fitted Grove Lens IV: personal wild plant regrowth time 50% shorter, +2 wild plant material (previously 40% and +1); trail kit yield stays independent and pouch caps remain. Existing field press remains at most 2 tonics with Alchemy Kit, not a new recipe.
- Fitted Sentinel Matrix IV: incoming damage factor 0.90 (previously 0.92), dodge recovery factor 0.85 (previously 0.90). Existing armor and gear factors retain their independent semantics. Only one module fitted, free safe stow/refit, no stacked ranks.
- J adventure journal tracks exact next personal requirement and moves to History on rank IV; I Equipment wrist shows earned rank and effects. Existing saved full Adventure Loadouts already preserve the selected wrist. No new item IDs, slots, art, reward ledger fields, RPCs or v17 schema change. Earlier builds continue deriving their former ranks via build-gated client rules.

## Tests completed
All seven suites passed on each of exact recovered source, exact 3248 native PCK and 3247 base pack + exact 3248 Windows bridge and its embedded flow. Harness executes assertions, not release-mode --self-test.

| Suite | Checks per surface |
|---|---:|
| Wrist Apex | 25,185/25,185 |
| Wrist Mastery | 1,725/1,725 |
| Wrist Modules | 417/417 |
| Grove Field Press | 74,807/74,807 |
| Attuned Triads | 526/526 |
| Guild Caravans | 238/238 |
| First Journey | 47/47 |
| Regression total | 77,760/77,760 |

Focused tests: boundary matrix on earned receipts, existing build projections and mutually exclusive effects; four invited heroes actually complete Heartwood (212 authority combat steps, 4 survivors, 8 real dodge inputs). Two heroes with distinct controlled prior Rank III receipts earn IV via their own victory; observer does not advance, other participants get no blanket unlock. Actual route tracking, wild grove walking, committed extra harvest with exact independent rest, depleted-node and input replay, pouch limits, field press unchanged, true damage and dodge clocks agree with inventory projection, free stow/refit, cold v17 equality, forced write failure preserves selected wrist and disk. Controlled prior receipts were seeded only in isolated fixtures; this does not represent two players each completing every historical prerequisite from scratch. Guild Caravans exercises all three actual cooperative expedition victories; First Journey 9,019 authority ticks. Expected forced-write errors are part of the negative tests. Existing Attuned Triads harness emits the known one ObjectDB instance exit warning, with no failed assertions.

## Release artifacts
Source patch SHA-256: `84cefc59567d6d3818f94dd905e717c81ccf35eca6d4e67f91ade6921b01c802`; 120 individually pinned patches replay from retained exact 3128 archive; 328 restored code/config files match editable candidate. Native 402/408 entries exact unchanged, 6 compiled scripts replaced; embedded flow 99/105 exact unchanged, 6 compiled scripts replaced; 6/8 bridge entries exact unchanged, and all six existing large graphics pack pins retained. No art substitution. Exact prior Linux boot prefix unchanged apart from embedded-size field.
- Native pack 5086984 bytes, SHA-256 `39105353b65a76d4a360ea37414e660a40c45ed2ce0aa326748038ba2a848e20`.
- Embedded native tail 5086996 bytes, SHA-256 `9bb5c0118d3e76a009d77babd18aa75982186d4b2aa05a1f78633bdad286ee62`; executed Linux SHA-256 `f8c393d3c355f1f5c29bcb2932ca44b7fd497a7abbb037a5e1dd3f0eab1c2926`.
- Windows bridge 1110332 bytes SHA-256 `fdaac19ca7c9393a9ff97718b00fb18a4925999770fa9f2a6e851daa9e2049af`, embedded flow 1101516 bytes SHA-256 `c9eb867b2882ff8ff93afc64c76e3d674ca259dc227af89fc004aa555e13220c`.
- Reconstructed exact 3248 → 3247 → 3248 native executable opened the same isolated cold v17 fixture, acknowledged supervised checkpoint, verified TLS WebSocket upgrade on loopback, and preserved exact ledger bytes each time.

## Limitations
No GPU/display for fresh rendered screenshot. No new art shipped. Native Windows installation/update on physical hardware and two-home external-network reconnect progression remain blocked by hardware/access. This is an isolated authority/pack/loopback result, not physical Windows, WAN, Steam readiness, production MMO scale or soak evidence.

## Promotion
All 78 immutable R2 chunks read back byte-identical, all seven complete committed and candidate Worker modules matched, eight existing bindings and exact runtime exports/container unchanged. Candidate Worker `5052b6ea-50c1-4989-88ef-c46cd674bc41` uploaded and subsequently deployed. Promotion requires actual branch lease, fresh private native ready/empty heartbeat, absent competing intent, own short-lived target marker, actual new native ready heartbeat, marker clearance, public health and coherent exact Windows channel. No new services, identities, saves, or policy changes.

### Live verification (December 26, 2026 Pacific)
- Existing branch parent `97ba262719ac3056dee9d8f0f191b837b981c7f8`; staged exact commit `d904905c53536da3d2f42ac73269e9b8b88f3191`; 19/19 exact GitHub readbacks before deployment.
- Promotion rechecked public ready, prior 3247 native private ready/empty (53451ms old at deployment), actual active worker and latest candidate, no earlier competing intent. Own short-lived target-specific marker was read back and rechecked against the same branch.
- Existing Worker deployment `08cec742-72f7-4ba1-b94c-ac2ddd5ef559`, 100% candidate `5052b6ea-50c1-4989-88ef-c46cd674bc41`; private native heartbeat build 3248, ready true, occupied false, age 7252ms, public health ready. Cleared only exact own marker and confirmed absent.
- This final commit aligns existing Windows channel with exact candidate bridge and source/native pins, subject to final optimistic branch update and remote readbacks. No realm state wipe, no alternate launcher, no extra service, no interruption of active players.
