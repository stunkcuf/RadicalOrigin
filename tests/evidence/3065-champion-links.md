# 0.30.65 coordinated champion hunts

## Design
- Optional 12-second cooperative counter window on each regional champion.
- Two distinct negotiated clients must land actual same-foe dodge-counters.
- Each linked hero still alive and in territory at defeat gets one higher-value
  normal transaction (3 Aether, 75 XP); ordinary contributors still receive
  2 Aether, 50 XP and unchanged personal salvage. No new schema or permanent flag.
- Private bounded status packet shows open, waiting, linked and earned states;
  travel/disconnect and disengage clear the appropriate transient records.
  Solo repeated counters, old clients and spectators cannot form a link.

## Local checks
Exact exported pack: both champion arenas with actual Shift warning resolution
and basic attack; same-hero/legacy refusal, expired window, successful lethal
second counter, abandoned pair loses extra reward, private status and cold v14
ledger. Source regional champion and resonance regressions also pass.
Headless Linux only. TLS/release gates pending.

Full exact exported campaign and realm self-test passed with no script errors.
Exact prior regional champions, resonances, dodge counters and dispatch tests
passed. Both locally staged candidate and recovery Worker fixtures passed.
The legacy build remains the published launcher and hosted realm. A separate
candidate checkpoint will preserve the exact exported binaries while TLS and
guarded promotion are pending.

## Exact supervised multiplayer TLS

Passed 3064 → 3065 → cold 3065 → exact 3064 recovery → 3065 forward.
Two updated clients physically walked to Amberwake, used the game controls
to dodge actual warnings and land counterattacks, saw authoritative linked
status and completed the hunt. Both received personal 3 Aether/75 XP and
E-collected personal Sunresin. Every cold ledger profile matched expected
v14 data exactly; fog never rewound and the prior server allowed additional
resin gathering. Headless Linux clients and native authority, not native
Windows or graphical verification. A pre-existing engine ObjectDB exit
warning occurred on clients but no script errors or exit failures.
Remote hosted parts, Worker staging, live promotion, and launcher publication
are still pending.

## Supersession

The verified 3065 candidate was not separately deployed. Its exact artifacts
remain preserved. Champion links were integrated and re-tested with actual
two-person TLS combat, personal reward, salvage and cold/recovery/forward
in the live combined [3066 milestone](3066-journey-board.md).
