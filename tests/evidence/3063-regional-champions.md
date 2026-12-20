# 0.30.63 — regional champions

## Player flow

Explore east of the Eldryth Waystation to **Amberwake Colossus**
(160, -130) and northwest to **Veilthorn Ravager** (-218, -354).
They are optional, off the trade roads, marked by original small stone
and crystal rings. The target card, nameplate and trail sense identify
them on 3063 clients. Existing clients can fight and earn rewards without
a new protocol row, but use their prior generic labels/art.

- Amberwake: 336 HP; Stonebreaker and Runic fracture; below half HP
  Thorn bloom joins its rotation. Personal Sunresin salvage.
- Veilthorn: 384 HP; Raking charge and Grave howl; below half HP
  Prismatic lance joins its rotation. Personal Wayfarer tonic salvage.
- At half health, new telegraphs shorten by 18% and their attack damage
  increases by 16%. Already-started warnings keep their geometry, timing
  and damage; there is no surprise hit or extra shield.
- Each eligible attacker or successful healer receives **2 Aether and
  50 XP** (subject to existing caps), with their own typed E-to-collect
  salvage. A nearby spectator earns neither. Three-minute shared respawn;
  leaving an active fight resets the champion on return to its arena.
- No new durable fields; same v14 ledger and old protocol shape.
  Award operation updates only existing progression and Aether counters.
  Existing transient loot limits, expiry and durable collection rules apply.

## Isolated verification

- Exact exported 3063 Windows-format pack: both champion spawns and terrain,
  real contributor basic attacks and healer wound credit, phase crossing does
  not mutate an active cast, shorter phase two wind, actual warning resolution,
  outside-territory damage refusal even when a cast touches an outside player,
  typed loot E collection, shared cooldown across departure, no spectator
  rewards and complete ledger reload. Explicit reset and dry arena checks.
- Actual two-client 3062/3063 TLS fight at Amberwake: each independently
  executes normal movement, Tab, attacks and E collection; both observe a
  warning and the second phase. New client's world ring, crest and enrage
  nameplate inspected in the running scene. Both earned 2 Aether, 50 XP and
  one Sunresin. Isolated restart/recovery/forward verifies exact profiles,
  recovery gathering and monotonic fog. No live accounts used.
- Full exported campaign and realm self-test: a first story-mode art typing
  error was corrected, final full regression logs contain no script errors.
  Exact F8 report regression, named patrols, density, counters, matched
  loadouts and dual dispatches. Prior 3062 launcher installs and repairs
  the exact candidate, rejects incorrect manifests and launches offline.
- Candidate/recovery Worker fixtures and 22 immutable private native
  chunks verified byte-for-byte. Worker version 46 staged, matching all
  seven modules, runtime, handlers, container exports and existing bindings.
- The release-native diagnostic flag --authority-self-test segfaults with
  both exact 3062 and 3063, same known issue as 3044; debug-engine authority
  only and normal exact native supervised TLS pass. No native Windows
  runtime, graphical screenshot or two-external-home test is available.
  Second champion has model/ledger testing, not a second end-to-end TLS fight.

## Live release

Worker 46 0242d710-e98e-4a54-9cc1-b230007c5b0e, deployment
5c83dc0e-d929-4f68-a964-fbe922110a90, published 2026-12-20
04:24:08.374971Z after fresh empty-ready prior build 3062 at
04:23:51.990Z. Same named instance restarted at 04:24:52.919Z per
instance listing (detail endpoint temporarily stale); new native ready
04:24:57.865Z. Two private checkpoint archives confirmed, target-specific
maintenance marker closed at 04:25:27.476Z, public health HTTP 200 ready.
Windows feed, native tail and launcher identity match exact 3063.
Prior Worker version 45 and v14 schema retained for code-only recovery.
