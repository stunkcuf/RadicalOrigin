# 0.30.59 — precise dodges and counterattacks

A Shift dodge starting inside a live enemy warning and still protected when
that same cast resolves creates one three-second counter opportunity. Hit the
same enemy with a basic attack for +20% damage, then return to the normal
damage. It works both when the dodge moves outside the geometry and when its
immunity protects inside it. Other attacks, enemies and rejected attacks do
not consume or receive the bonus. Actual incoming damage cancels it. Generic
immunity, movement without a dodge, a failed/cooldown dodge, cover, expired
cast, death, safe camp, invisible enemies and incompatible clients cannot
grant the opportunity. Armguards retain their existing dodge windows; no
change to movement, cooldown, rewards or durable schema.

A bounded, private, zone-scoped reliable receipt carries the source foe and
remaining time, with a brief spent indication. The basic slot gains a small
highlight and countdown bar while ready. No new public roster fields or RPC
methods. Old authorities and non-opted-in clients keep the earlier behavior.
The state is never saved and clears on travel, death, restart or link expiry.

## Local evidence

- Source and exact exported Windows-format pack: all 18 normal/enraged
  geometries, same-foe guard, exact +20% actual HP delta, single consumption,
  wrong-target/cooldown/out-of-range/expired/legacy rejection, real damage
  cancellation, exact wave and public Heartwood/Tideglass impact loops, strict
  packet validation and four viewport bounds using the game HUD layout.
- Actual fresh Mage walked to Rootguard using keyboard input, selected via Tab,
  Shift during active Root Crush, observed private three-second view, actual
  Arc Bolt damage of 31.2 then 26.0. Repeated on exact exported game data;
  leaving cleared the receipt. New client on exact 3058 saw no phantom
  counter; its actual damage was normal.
- Exact self-test and previous armguards, enemy cast readout, weapon choice,
  armor, battle sense and signal shelter tests passed.
- Prior 3058 launcher installed exact hash and rejected bad publisher,
  partial/corrupted updates, repaired cache and launched offline. Both Worker
  fixtures passed with pinned candidate/recovery native tail data.
- Graphical/Windows external test remains outstanding. Headless test observes
  actual authoritative state and real UI input, not rendered screenshots.

## Exact TLS and private candidate
- Exact native 3058 -> 3059 -> cold 3059 -> 3058 recovery -> 3059 forward.
  Rook (3058) and Aster (3059) both approached Rootguard and evaded the same
  cast sequence 2. Rook's actual accepted basic dealt 33.1 (normal 33.0649),
  Aster's basic dealt 34.4 (normal 28.7007 times 1.20). Current Aster on
  prior authority dealt 28.7 (no phantom counter). Restarts, prior recovery
  and forward kept exact two v14 profile ledgers, equipment, advancement,
  exploration and fresh resin earned on recovery. Counter cleared on login.
  One older recovery client emitted a nonfatal two-object shutdown warning.
- All 22 immutable private chunks matched byte-for-byte; previous Worker and
  staged candidate seven modules, runtime, handlers, bindings matched.
  Candidate version 41 is staged, not yet deployed.

## Live promotion

- GitHub verified candidate committed before promotion. Fresh prior empty
  observation 2026-12-20T03:30:51.439Z; Worker 41 6dc6dbaa-757a-4081-9933-917c07359ad2,
  deployment 9697e6c2-8100-4bd8-8c93-84fbc7dd6e01 at 2026-12-20T03:31:25.483141Z.
- Same named instance restarted 2026-12-20T03:31:52.382Z; actual native 3059 ready
  2026-12-20T03:31:57.090Z; two private checkpoint archive keys confirmed by
  metadata. Target authorization closed 2026-12-20T03:32:18.988Z. Independent
  public health request returned HTTP 200 and body ready.
- Matching Windows and native artifact references published after readiness;
  exact 3058 Worker 4de2f913-6dd6-400e-8484-88d2b12259c4 remains compatible recovery.
  No state rewind, player-data inspection or new hosting resource, binding,
  permission, lifecycle or billing policy. External Windows and graphics
  remain unverified.
