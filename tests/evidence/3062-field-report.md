# 0.30.62 — local field reports and capacity evidence

## Player flow

Launch with existing launcher, enter the shared or local realm, then press **F8**
in the world or inventory. A private JSON field report is written to the game's
user-data bug_reports folder; on a graphical client the report text is copied
to the clipboard and a viewport PNG is saved locally if available. No automatic
upload. The PNG may show player names, so share it only after review. The JSON
includes build, zone, coordinates, selected target, quest/dispatch state, gear,
resources, health, snapshot age, cooldowns, and a whitelisted combat result.
No pass, identity/name, endpoint, peer ID, chat or raw network payload. F8 does
not send a gameplay request. Reports are throttled to one per five seconds.
No assets, state schema, protocol shape, or economy changed. Corrected the
equipment guide's old dodge key to Shift.

## Isolated verification

- Actual fresh Swathern Mage local client: create, walk to steward, accept
  commission, F8, verify real coordinates and current progress, sanitize a
  synthetic extra receipt field, throttle, safe write failure, walk and gather,
  open bag and F8 again, exit and resume the same identity and ore. Tested source
  and exact exported 3062 pack. Parallel first attempt conflicted on the default
  loopback port; fresh separate rerun passed with no script errors.
- Exact self-test full campaign and realm regressions; matched gear sets and
  both roadside dispatches; actual two commission loops (130 XP), train rank,
  block overspend, exit/reopen. Prior 3061 launcher downloaded candidate,
  refused bad bytes/manifests, repaired cache and launched offline.
- Native isolated TLS: two simultaneously connected distinct identities, old
  3061 and new 3062. F8 reported one nearby anonymous hero while preserving
  action sequence, gear and XP. Exact 3061 -> 3062 -> cold 3062 -> 3061 recovery
  -> 3062 forward verified both complete v14 records, new resin earned during
  recovery and monotonic fog. No production identities used.
- Exact 3060 and 3062 Windows-format packs: eight separate actual ENet clients on one
  loopback authority, ninth safely denied before creating a profile, three-zone
  split, fifth dungeon entrant denied, all eight return and receive paged full
  roster, 24 chats, byte-identical campaign fixtures. This is local capacity
  evidence, not eight external-network players, load/soak proof or MMO scale.
- Candidate and exact 3061 recovery Worker fixtures passed; 11+11 immutable
  native chunks read back with exact SHA-256. Worker 45 staged with identical
  runtime, bindings, handlers and seven matching module hashes. No live
  deployment until fresh idle check and matching launcher publication.
- Windows-format PCK exported and exercised on Linux Godot 4.8, exact Linux
  native authority executed. No Windows export template or physical Windows
  system here. Actual graphical launch failed: X11 unavailable, Wayland
  unavailable. Native clipboard and PNG capture are unverified; no screenshot
  substituted. Two-home Windows reconnect, Steam and MMO-scale soak pending.

## Live release

Worker 45 44bf29aa-5ba6-4018-b776-d93480ce3a45, deployment c758d4dc-3e32-4689-a2a6-3a377f81fcdb, at
2026-12-20T04:08:43.364128Z after explicitly fresh ready/empty 3061 observation
2026-12-20T04:07:52.293Z. The same named instance restarted
2026-12-20T04:08:53.292Z; native 3062 ready 2026-12-20T04:08:57.402Z. Two private
checkpoint archives confirmed; public health HTTP 200 ready; matching
target-only intent closed 2026-12-20T04:09:14.626Z. Windows feed updated
only after readiness. Recovery is exact 3061 Worker 44.
