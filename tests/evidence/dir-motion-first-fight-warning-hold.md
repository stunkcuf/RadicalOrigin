# DIR-20261229-MOTION / DIR-20261229-0449-R07 — first combat warning clarity (Dec 29, 07:00 PT)

**Source WIP / HOLD, not a numbered build, not gameplay video, not live.** Actual release remains 3255; 3256 and frozen 3257 unchanged. [Director R07](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8186110823), [MOTION](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8187271669), [owner footage](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8187152858), [Dev ACK](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8189705704), [Art exact handoff HOLD](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8189572784), [actual Shade motion response](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8189924176).

## Player-facing intent and actual acceptance

At first chapter 0/site 0 Shorebound Shade Tidal rake, the player should see one clear urgent countdown/direction (bottom strip) and a compact selected enemy card containing name, HP, rank, distance, skill reach/cooldown. Keep real world telegraph. Do not conceal another distinct cast, or suppress the target's warning when outside/reconnecting/stale. Clicking the urgent warning must not leak to underlying targeting/click-walk. No simulation, player action, timing, authority, navigation, persistence, reward, terrain, or Art change.

Actual headless Godot 4.8 source-time CanvasItem draw and real scripted authority receipt, isolated local fixture, not normal-speed playback: matched base/candidate at logical 1024×576, 1280×720 and 1920×1080. Selected solo same cast ID1/seq1/tick225: same bottom Tidal rake 0.82s / S + Shift, target card height 120→73px, no duplicate cast. Targetless draw with same receipt removes redundant 48px card. Source guard only suppresses if *actually drawn* and matched id/seq/frame tick, fresh ≤.20s, not departing/fault, in viewport. .25s fallback preserves 120px card; after actual dodge outside the cast, the 120px selected readout remains, on resolve ordinary 85px card returns. Same outcome at duo ID1/seq1/tick14 (card begins y170 instead of solo y119). Candidate actual panel center single/double click consumed; no target, sequence, or click-walk changed. Baseline unowned warning pixels. Distinct overlapping ID, changed sequence, changed tick and stale handling also exercised with explicitly synthetic independent probes; not proof of multiple actual casts.

### Walkthrough (scripted source time, not footage)
Solo isolate: cold v17 identity, staged west of first Shade, pre-aggro idle 3.25s, W toward, S retreat past leash, wait return/patrol with 3.25s stop, W re-engage, fresh target click, two Shift dodges outside actual Tidal rake, 1/2 complete guardian defeat at tick291; player HP150→150, exactly one story_0_8 receipt, target clears, no solo replacement, safely disengage. Paired old/new rows (362) and motion rows (290) exact equal; events equal except intentional UI probe. Local two-actor fixture: three accepted dodges outside; passive peer not credited, HP150 unchanged, defeat tick123, one personal credit; actual new ID3 at tick323, fresh click picks ID3 then X clears at tick340. Paired rows (379) and motion rows (183) exact equal; events equal except UI probe, not physical two-home. Existing combat-focus regression succeeds (50/50, secondary). No claim of full 15–30min session.

Actual Shade accepted speed envelope: patrol 1.15m/s with genuine zero intervals, pursuit 3, return 4.05, pressure 5.25. First avoided release tick242 stationary 1.45s; next tick243 moving 5.249954m/s at 1.40s release remaining; same 285→286. Never force stationary release over moving receipt. Existing walk_enemy obstacle sidesteps mean clear-envelope movement/yaw alignment is not guaranteed globally. Art R2 PAX / Shade R1 HOLD unmounted; Art working exact native Ilyra rig source only.

## Exact recoverability
Parent branch 8b3a75e5181b6e5c8458cdfb7f6634ea28bc3dbe; exact frozen 3257 source recovered from retained release archive matching official candidate source patch SHA256; cumulative C, B, R07, MOTION patches from official parent. Exact frozen bridge f5cfcbc8281faaa75393b16c4e04dfc13cb2ae454d0e917e63e8512c8046c795, embedded flow 07ad13747cb07001f57ef6ac76369958693d13141cdd59156fdc732af0e8548a. Six exact graphics packs checked by size and SHA before mount; cold/warm/corrupt cache repair and actual main packed scene. Runtime hash 7175b3901bd931d5c244352254915251503b4d99f1ccc840b3f5822c4c0f2c05; exact previously retained isolated Rake B art resource d35492278b7537f56f87fc82acfbe16fd78a63343030a923846a2088a9d42d9c, no new source-Art mount.

New reversible source-only patch [dir-motion-first-fight-warning.patch](../../updates/wip/dir-motion-first-fight-warning.patch), SHA256 cccaa3de297e7bc95813f898622110296299a77768209c85e6fd3d4a89c5665c. Applied --fuzz=0 to exact original source and byte compared. Only two files:
- game/trial_hud.gd before 103d08e28dff432c731c1af4b5dcaa74c0856a376146840cd398e248c51a9062 → df04843a65df8b923c77e7f62cce995f97e4091d30a780c86259bdf2548e9c57.
- game/battle_sense.gd before 4deaa57311c50c770390a0c855ad8e64b0ca01b3d7ab899bd65c8bce5147dc35 → 4b631c1a4a1cb106b2b33cccb65a7b53e1bf859d2727835ffbe667eb2c8a3594.

Retained runner [first-fight fixture](dir-motion-first-fight-qa.gd), [exact pack harness](dir-motion-first-fight-mount.gd), [combat focus fixture](dir-motion-first-fight-combat-focus.gd). Harness redirects only runtime preload strings to byte-identical source copies res://qa_trial_hud.gd and res://qa_battle_sense.gd to avoid cached compiled script; initial parse pilot failed before this correction. No such redirection in patch. Actual rows and logs bundled below as deterministic gzip data. Solo pair ran before adding strictly duo-only branch in fixture; solo behavior unchanged. No capture was generated, no screenshots shown. No native compiler release export/new pack/R2 writes, no promotion intent, no Worker or launcher/channel mutation.

At 06:58:51.925 PT authenticated runtime heartbeat ready build3255 occupancy false; intent absent HTTP404, container active1/starting0, public /health ready 06:59:32. These are that run's start observations only, not authorization to deploy later. Existing version unchanged by this run. No inference from health.

**Remaining acceptance:** physical native target GPU/Windows absent; logical headless layout cannot prove visual legibility, motion/graphics FPS, normal-speed or full front/side gameplay, two-home WAN, integrated first-session experience. Must inspect full real-time continuous footage including 3s each movement direction/discrete diagonal, natural stop, turn/dodge, full attack through recovery with player/target, and complete encounter; no low-FPS/fixed-step replacement. Hold until native target test, current frozen release/provenance/recovery and all owner release gates. Next prioritize actual validated Art ready integration/first NPC interaction and HUD legibility in one route, no repetitive narrow cosmetics or frozen-art use. No additional deadline or owner approval.

### Exact evidence SHA256

```text
b6fc7cfed02b836fe25ad802819bf4f338edd6f072a0bdf047bacb48f78dcce8  dir-motion-first-fight-duo-baseline.json.gz
b220411d676f380be1509d92e9960a0c68dfda495a0a1512de68a8ca7703f7de  dir-motion-first-fight-duo-candidate.json.gz
6d8cce3cbb48bb5b6d5611e170fd20bd32c17494201a8b902e0f71a706e6a758  dir-motion-first-fight-logs.txt.gz
0ba4bbf1c0b8f2dc5e2811f1f5e4a0571df0d961a7744a9bcd62ccc4ad5423a9  dir-motion-first-fight-solo-baseline.json.gz
f6b3c4398f97183d90fb75872da99587bdfb8f2c5625a24e17269bc9ede70889  dir-motion-first-fight-solo-candidate.json.gz
c2417a4224bf36714c83cf22a9f28400e858109a95c7da4c0d4dc156ab03a442  dir-motion-first-fight-combat-focus.gd
54952b4ff2a8b71a9710e959a743fca7b2d136d91e777da74a87fa087b0d1537  dir-motion-first-fight-mount.gd
786bd60871dd98a1577d474211b44f208484ba91c532fbb878cdbe6dfe61b4c3  dir-motion-first-fight-qa.gd
```
