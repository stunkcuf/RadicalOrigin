# 0.30.43 combat feedback — verified live release

December 19, 2026 (Pacific). Source and candidate commit: `9a81d0a31c8944b91c8ad194384176490d88fcc7`. Exact Windows PCK 7,298,400 bytes, SHA-256 `e4a71b3dd1564304c48de1ab9ddfb21ae6974faa81e49645f6a6c13b1df335ce`; native tail 7,298,408 bytes SHA-256 `f41bd08f56196a05c5a004b78d37982c444569b6ee7954301faf567fc8cd263c`; reconstructed native executable 83,126,384 bytes SHA-256 `5ca5ef2fb271eca10faa765438315e9ff37aaf6f6c424c87d7d71e6d6427a255`.

## Test results
- Exact exported pack self-test passed after clean import/export. Source contract tests verify actual HP delta capped at 7.4, multi-hit 67 damage/two hits/one kill, support without fictitious damage, bounded private report validation/throttle/reset, and separate skill reach.
- Exact Windows-format data against real isolated dedicated authority: create Ember, protected Waystation rejection, walk 17.5m to a hunt, Tab target, rejected out-of-range action, move closer, 22 HP actual Arc Bolt, cooldown rejection, lethal damage and Aether reward, exit/resume the same hero/reward and no stale report.
- Exact 3043 field relic QA passed. Exact prior 3042 launcher verified patch installation and offline/corruption protections. Source staging rejected three corrupt inputs and overwrites.
- TLS supervised 3019 → 3043 → 3043 cold → 3019-v12 recovery → 3043 → 3043 cold preserved both isolated identities, supplies, advancement, recovery-earned commissions and resumed XP. No production profiles were altered for QA. All 11 candidate and 9 recovery digest-keyed parts uploaded/read back verified; 51 pinned runtime parts verified in Worker fixture, including readiness, guarded intent, occupancy, admission and checkpoint rules.

## Production
Fresh empty population check and two private checkpoint archives were confirmed before the guarded promotion, then the same named instance restarted into Worker version 22 `5491afba-6693-4896-8b6b-3e216e01978d`, deployment `de231f2e-4d12-48ae-a2c6-dc9d99c8c0b8`. Private actual-build readiness: 2026-12-20T00:10:58.469Z, and rechecked at 00:11:52.958Z (3043, ready, empty), same named instance running, public /health ready. Intent closed after verification. Recovery remains v12-compatible version 19 `8926766f-87b0-4c71-b283-f0173a2df21c`. No new resources or billing changes; always-on hosting configuration retained. No proof of 24-hour uptime.

## Limits
This is combat feedback, not a numerical damage rebalance or auto-pursuit. Older authorities safely omit receipts. Native Windows two-home playtest and screenshots remain unverified; headless rendering lacks a display texture. Existing characters were not changed for testing. No claim of Steam-scale readiness.
