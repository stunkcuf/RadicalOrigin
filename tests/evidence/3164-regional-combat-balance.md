# 3164 — Regional combat and cooperative quest credit

**December 22, 2026 · LIVE 0.31.64, cumulative 3163 + 3164.** Verified against exact 3163 Steady Expeditions and the 3162 live baseline. Held while occupied; promoted only after fresh ready/unoccupied heartbeat. No forced disconnect, wipe or new realm.

## Playable change

Regional story guardians now lock their health at the first combat engagement using living, arrived heroes inside the existing unobstructed combat territory. Solo remains 1.0×; two 1.5×; three 2.0×; four or more 2.5×. No rescale or healing midfight; complete disengage resets the next census. Players must still land damage or perform valid support and meet existing personal quest criteria; no passive reward. Scaled ordinary guardians remain interruptible on both authority and client snapshot classification; explicit bosses retain protection. No save/wire changes or art/audio changes.

## Controlled comparisons

Fresh unmodified four classes, two mixed pairs and all four classes in seven regions, first guardian of each. 0ms and 350ms synthetic delayed dodge intent; no real WAN latency claim. Actors begin near the actual guardian through an isolated v17 fixture, then use real queued actions; actual stored quest credits are counted. 98/98 defeats in baseline and candidate; full participating hero credit improved from 88/98 to 98/98. Separate 99th case grants only the fighting hero credit (three idle bystanders receive none); all candidate cases had no knockdowns. Damage/healing figures in logs are net per simulation tick, not combat logs of raw incoming hits.

| Four fresh heroes, no synthetic delay | 3162 time / credit | 3164 time / credit |
|---|---:|---:|
| Shattered Shores | 0.05s / 2/4 | 1.65s / 4/4 |
| Mystic Forest | 0.05s / 3/4 | 1.85s / 4/4 |
| Northern Relays | 0.05s / 3/4 | 1.85s / 4/4 |
| Dusk Wastes | 0.05s / 3/4 | 2.45s / 4/4 |
| Astral Vale | 0.05s / 3/4 | 2.80s / 4/4 |
| Island of Light | 0.05s / 4/4 | 3.40s / 4/4 |
| Sanctum Prime | 1.85s / 4/4 | 5.65s / 4/4 |

### Dungeon continuity

42 exact baseline / candidate scenarios across Heartwood and Tideglass (four solo roles, two mixed pairs, full groups; synthetic 0/150/350ms dodge delay). All passed without knockdown or valve reset. The inherited 3163 locked phase HP improves full-group no-delay clear timing from 7.20s to 11.05s Heartwood and 9.35s to 12.85s Tideglass; solo timing unchanged. Group census behavior, late arrivals, nonparticipants and veteran variants covered in prior 3163 phase QA.

### Release verification

- Source, exact dedicated pack and exact launcher bridge mounted on prior dedicated base: regional 99/99 including spectator case and focused census, lock/reset/cap and interrupt checks; dungeon benchmark 42/42; Chapter Trail 108/108; Cooperative Dungeons 146/146; Cast Interrupt 70/70; Expedition Phase Health 144/144; Full Kit 208/208.
- Native executable ran isolated v17 supervised startup and TLS WebSocket upgrade with unchanged synthetic ledger. 403/408 prior 3163 native resource entries byte-identical; only five updated compiled scripts. Reconstructed native from 3163 produced the same SHA as staged pack. Six existing client art pack pins preserved. 74/74 R2 chunks authenticated and read back exactly.
- Source recovery: retained 3128 archive plus 36 pinned incremental code patches, including exact finalized 3163 source and 3164 patch applied successfully. Existing missing raw source artwork remains unresolved; no substitutes introduced.
- Worker version live: f507acc3-a61f-4641-9326-57886c99aacc. Seven runtime modules retained; only build pin module changed, eight bindings inherited and exact compatibility/runtime/exports/containers verified. Verified fresh 3162 ready/unoccupied, exact executable target marker, matching 3164 ready heartbeat and HTTP 200; own marker removed. Worker deployment a6d6e192-dfbf-4245-9c68-11c010397476. 3163 was incorporated cumulatively, not separately activated. Never downgrade a newer build.
- Real Windows gameplay, external WAN latency, GPU/frame time, larger population and Steam remain unverified. The timing values are fixture simulation times, not real-world performance measurements.

Live release pins and matching launcher channel: [3164.json](../../updates/candidates/3164.json). No audio or new design art investigation.

## Owner feedback following this work

The owner reports the opening trailer audio now works. He reports the beginning quest is confusing without explanations and easy follow-through, and that characters/weapons and weapon-specific attacks/actions need visual and gameplay improvement. Roadmap reopens R02 and prioritizes R03/R07. This release does not claim to have implemented those additional requests.
