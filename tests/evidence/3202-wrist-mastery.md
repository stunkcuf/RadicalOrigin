# 3202 Wrist Mastery — live release evidence (December 24, 2026 Pacific)

**Status:** exact Windows launcher bridge and dedicated native authority 3202 (0.32.02), existing realm and v17 ledger preserved. No new asset, schema, wire fields or access/hosting changes.

## Player walkthrough
1. Launch the existing Windows launcher and Start Game / resume your existing hero.
2. Press I, Equipment, Wrist (equipment page two). Select Grove Lens or Sentinel Matrix. Choose Track wrist mastery; J → Available shows the next exact personal requirement, J → History records mastery after it is earned.
3. Grove Lens: finish three personal Lumen Commissions, fit Riverstride from Renn after the river proof, then complete Echo Atlas and claim the Wayfinder Compass from Vey. Fit Grove Lens in a safe stopped position. New personal wild-plant regrowth is 40% shorter (900 → 540 ticks at the tested grove); gain +1 material above your earned trail kit yield, capped at the existing pouch limit. No bonus on creature salvage, trades or recipe/quest awards, no retroactive rest change.
4. Sentinel Matrix: three personally credited Ashglass victories, one Heartwood and one Tideglass. F2/F3 can form a consenting party or play individual trips; each hero must earn their own credit. Fit the Matrix while stopped and safe. Incoming damage −8% and dodge recovery −10% (distance and protection unchanged). Only one wrist module may be fitted at a time; swap/stow free. No automatic fit, no new spending.
5. Exit/resume: rank derives from the existing personal receipts and selection persists. Your friend's receipts do not unlock your item.

## Exact isolated QA (not a physical Windows or WAN test)
| Suite | Editable source | Exact native pack | Exact embedded Windows flow |
|---|---:|---:|---:|
| Wrist Mastery | 1,725/1,725 | 1,725/1,725 | 1,725/1,725 |
| Wayfarer Circuit + Sentinel mastery | 365/365 | 365/365 | 365/365 |

Mastery: 1,680 rank/effect/legacy combinations plus 45 stateful checks. Two consenting personal heroes. Controlled three prior commissions and Atlas survey proof, cleared overworld foes for focused collision-guided movement; queued river evidence, genuine Riverstride fitting and final Atlas hand-in, both groves, personal yield and regrowth, repeated interaction, stowing/refitting, pouch cap, cold v17 and intentionally failed fit atomicity. Hero 1 travelled to both groves, Hero 2 was positioned for their independent harvest. Rank III earned after real turn-ins. The focused fixture does not claim a full unseeded Atlas survey.

Circuit: controlled prior two Ashglass receipts; four classes physically navigated to Ashglass, Heartwood and Tideglass, achieved the third personal Ashglass, Heartwood and Tideglass victory, real signals and valves, all four survived, 12 Heartwood/Tideglass dodges; queued outpost dodge outside safe camp and authority damage (50 raw → 46), cold v17 and existing reward replay and failed-write protections. An initial test of dodge inside the protected hearth was invalid (combat skills unavailable); corrected the fixture to test the legal outside-camp action; all three final surfaces passed.

Regression (editable source): first journey 47/47 (9,019 ticks, reaches second settlement), economy 120/120, trail kit 821/821, wrist modules 417/417. Total 1,405/1,405. Exact Linux authority completed TLS WebSocket upgrade and supervised initial checkpoint against both existing v17 synthetic mastered fixture and circuit fixture, unchanged ledger; previous 3201 authority opened mastered v17 for non-writing compatible recovery validation only. No live downgrade. External test runners use actual assertions, not release self-test assertions. Synthetic TLS peers close abruptly after the validated 101; native emitted close-path mbedTLS/socket warnings, no ledger changes or startup failure in these isolated probes.

## Exact release identity
- Source parent 3201, source commit `acc3f003671b945ce122d220e4cc4bbbefb966f8`; patch SHA-256 `7add5ca65a688b264c4dd66a8e910dcb03654c20943aab6796d4a57fd3712bad`; 74 existing cumulative source patches including this one, pinned 3128 base archive.
- Native resource pack 4929224 bytes; SHA-256 `749afd30aba8421f425becfaea36d1b8140b8735f09618490fcf55c25649cf20`. 408 entries, 400 byte-identical, eight changed compiled scripts; immutable Linux boot prefix preserved excluding only embedded section size.
- Native reconstructed executable SHA-256 `fc6f5d4bbc470f9cf253a44d0dd7896357d2a6bcbd22424a491c2f25b8e2b796`; verified tail 4929236 bytes SHA-256 `2ee33fbded91ed60181885fcd420c1db551b57aee59c572ebe667205834ecd27`.
- Windows bridge 918460 bytes SHA-256 `e63dfc5b66b1d3fe80d6c98deb851e79a2bc894727fac11004233977ed15d0b4`; embedded flow 909784 bytes SHA-256 `408531eb7cb0e2960855689a77a8fc5151b1c0e4a3b8da44095d8d45023d0a0f`; the existing six full graphics packs remain untouched. Verified exact bridge and flow bytes, actual embedded flow mount.
- 76/76 immutable private R2 parts byte-for-byte readback. Seven complete Worker modules read back exactly, only build pin module changed; identical runtime exports/containers/compatibility, handlers and eight inherited bindings. Worker version `ec387421-f4f8-4c29-90ef-ba5bcceea77b`, deployment `7d7074b4-08fc-4f4b-abb0-cb0ba46d3fff`. No new remote branch, service, budget, access or media change.
- Fresh authenticated 3201 empty/ready, active 3201 version, matching branch/channel and no existing marker before promotion. Exact short-lived marker checked again immediately before deploy. Initial replacement container startup failed with exit code 1 and public health temporarily offline; existing alarm/backstop recovered without a downgrade or state replacement. Fresh private 3202 ready/empty in same application, public /health returned ready, own exact marker cleared and read back absent. Root cause of initial transient startup failure not established. No occupied session was interrupted.
- Graphical screenshot unavailable: this environment has no display/graphics device/Xvfb. New gameplay tested in headless authority/client-content harnesses, not rendered or on physical Windows. No new visual assets; the gather prompt retains the existing Trail kit label even when the new +1 mastery contribution is included in the displayed correct amount. Physical two-home Windows reconnect and measured Steam/MMO scale unverified.

[Roadmap](../../ROADMAP.md) · [Release candidate](../../updates/candidates/3202.json) · [Source patch](../../updates/candidates/3202-wrist-mastery.patch)
