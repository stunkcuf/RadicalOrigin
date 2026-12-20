# 0.30.66 — next-adventure journal

## Player flow

Press J in the realm for four optional, personal next steps: story, upgrades,
healing supplies, and co-op adventures. Click or press 1–4 for the corresponding
track/skills/bag/map action. The commission line follows the actual accepted
gather/forge/delivery states; after two commissions the journal prioritizes
unspent mastery, then affordable or missing gear. No auto-track, acceptance,
reward, spend or new inventory/save field. L retains the story; Tab cycles
through the previous realm journal, river notes and journey board. Returning
to J in the wilderness with river memories still opens the contextual notes.
The board shows no selectable suggestions when snapshot state is missing,
downed, stalled or storage is paused. Existing guidance and story identity
are retained. No external assets or licenses added.

## Isolated verification

- Actual fresh local Swathern Mage: create, open J and verify no route/action
  change, cycle old journal pages, click commission track with no acceptance,
  walk to steward, accept/gather/forge/deliver twice, verify advice at each
  acknowledged state, 130 XP, open mastery without spending, explicitly train,
  open inventory and track Ashglass, exit, resume the same character and
  recompute gear advice. Source and exact 3066 Windows-format pack passed.
  Geometry checked at 640×360, 800×450, 1280×720 and 1920×1080; affordable
  choices, older build and storage failure guards tested. This is not a
  visual rendering check. Contextual river notes, two blooms, sundial memory,
  partial resume, Riverstride craft and equipped restart passed on exact
  3066 after fixing the old capture fixture: teleport placements now wait
  .45 s for the real interaction cooldown rather than assuming 12 frames
  suffice. The initial 3066 test timed out before opening the journal; exact
  3064 passed, and the corrected 3066 test passed without game-code change.
- Exact full campaign and realm self-test, champion-link model, existing
  equipment resonance and courier dispatch regressions passed. Replayed the
  exact combined native build over 3064 -> 3066 -> cold 3066 -> 3064 recovery
  -> 3066 forward, with two updated heroes walking to Amberwake, timing
  actual dodge counters, seeing linked status/enrage, each receiving 3 Aether,
  75 XP and E-collected personal Sunresin. Both v14 profiles and new recovery
  resin retained. One inherited nonfatal two-object client exit warning
  (also observed in the 3065 test).
- Two actual mixed-version clients connected simultaneously on isolated
  native TLS. New client opened J, stale advice was refused, keyboard selected
  mastery without spending, explicit training persisted, and a different
  co-op route was selected. Both exact 3065 -> 3066 -> cold 3066 -> 3065
  recovery -> 3066 forward and direct 3064 -> 3066 -> cold 3066 -> 3064
  recovery -> 3066 forward passed, preserving each complete v14 profile,
  acknowledging new mastery, new resin earned during recovery and no fog
  rewind. Production identities not used.
- Exact 3066 eight simultaneous separate loopback ENet clients, ninth denied
  before profile creation, four-player zone cap, three zones, full paged
  roster on return, 24 chats and byte-identical campaign fixtures. This is
  measured local functionality, not WAN or MMO-scale evidence.
- Prior exact published 3064 launcher pack accepted the matching 3066 update,
  rejected bad manifest/corrupt/partial bytes, repaired a damaged cache and
  launched offline. No full Windows installer or native Windows execution:
  only a Linux export template was available. X11 and Wayland graphical
  launch failed; no fresh screenshot was fabricated. Steam and two-home
  native Windows reconnect remain outstanding.
- Candidate and exact 3064 recovery Worker fixtures passed, 11+11 exact
  immutable native chunks read back; Worker 48 modules, runtime exports,
  containers, handlers and strict bindings match expected byte hashes and
  existing configuration. 3065 was verified source/candidate but no live
  native or Windows-channel publication at preparation; 3066 includes it
  and uses the actual live 3064 compatible recovery, not an unpromoted target.

## Live release

Worker 48 8a3a885a-baea-41f0-85ae-1008a0081d36, deployment 373d6921-390d-446c-a263-901fb1e8d9b2, at
2026-12-20T05:06:17.402207Z after explicitly fresh ready/empty 3064 observation
2026-12-20T05:05:51.475Z. Same named instance restarted
2026-12-20T05:06:52.484Z; native 3066 ready 2026-12-20T05:06:57.226Z.
Two private checkpoint archives confirmed; public health HTTP 200 ready;
target-specific intent closed 2026-12-20T05:07:31.589Z. Matching Windows feed
after actual readiness. Exact live 3064 Worker 47 remains compatible recovery.
The 3065 candidate was not separately deployed and its exact original bytes
remain pinned; it is superseded by the fully tested combined 3066 release.
