# Two-way Camp Hearthways — build 3223

Candidate from exact live 3222. No new graphics, ledger schema, inventory currency or payouts.

## Player route
Earn the Camp Relay Pass with Wayfinder Compass, one personal Lumen Commission and one claimed memory. Rank I covers Lenswatch, Windward and Pilgrim's Rest; Rank II requires two commissions and three memories and covers all seven camps. Walk within the actual camp hearth service ring once per hero (not merely the surrounding map tile). Stand at a known settlement/hearth or an eligible camp hearth, Shift+U, Tab to Camps (or click the page button), choose the personally discovered camp and Enter. No cost, heal, reward, automatic travel or discovery by a friend. Both endpoints must be safe; downed, pending travel, invalid and already-present requests reject. Existing basin safe-start resume stays unchanged; far wilderness arrival saves the existing trail checkpoint.

A personal optional seven-bit camp mask is written atomically in the existing version-1 private personal survey (not in the v17 character ledger). Old surveys default to zero and require one precise revisit. The existing 3222 decoder reads the new optional field non-writing; older writers would discard it, so never downgrade live. Negotiated new action/feature/receipt ranges leave existing clients and town routes intact.

## QA
- Focused 2,807/2,807 on editable source, exact native pack and exact embedded bridge. Real Waystation-to-Lenswatch collision-guided movement and first precise hearth discovery; independent second hero and seven controlled physical camp positions, real queued camp-to-camp arrival, no heal, no currency or progress mutation. 128 masks across all seven destinations and three ranks; wrong rank/unvisited, coarse nearby presence not enough, legacy capability, malformed packet, direct bypass, danger both ends, duplicate queue, cold survey/far location, known selection and actual Shift+U/Tab/Enter client input and arrival receipt, intentional write failure rollback. Basin resume unchanged.
- 24,917 regression assertions per exact surface: 24,350 camp relay, 206 homeward, 194 frontier relay, 47 first journey (9,019 ticks), 120 economy. All five regressions per surface passed, with deliberate write-failure logs for fault injection.
- Exact native 399/408 resource entries byte-identical, nine updated compiled scripts; original bridge 6/8 unchanged; old flow 95/103 retained and two additional compiled/remap entries for survey. All six original full graphics pack pins unchanged. No substitute or new art. Original Linux boot verified and reconstructed compatible 3222 executable matches prior pin. Both exact native executables opened synthetic existing v17 unchanged, supervised durable checkpoint ack and loopback native TLS WebSocket upgrade. 3222 exact pack read new optional survey mask without writing. 95 pinned source patches verified and code recovered.
- No graphical display available; no fresh screenshot, physical Windows or independent WAN, Steam or measured MMO scale proof.

## Promotion
Pending final fresh occupancy, immutable readback, and optimistic existing branch release.
