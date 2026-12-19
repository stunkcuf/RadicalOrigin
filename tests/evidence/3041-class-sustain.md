# 0.30.41 — class sustain and fair enemy pressure

December 19, 2026 (Pacific). This is a **local candidate milestone**, not a live deployment or Steam-readiness claim. Published Windows feed remains 3039 and the hosted authority remains 3019. No Cloudflare, access-policy, live-save, main-branch or spending change was made.

## What changed

- Key 3 is no longer a universal free heal. Warrior **Brace** grants a 1.25-second authority-owned guard, Mage **Phase Ward** grants 0.85 seconds, Rogue **Feint** grants 0.55 seconds and recovers 0.65 seconds of dodge cooldown, and Cleric **Restoring Light** heals 40 HP. Cooldowns are 8/7/6/10 seconds. The same server-owned timer gates a Wayfarer tonic, making defense versus potion use a decision.
- Heartwood clears and the Heartroot Charm still matter: they add up to 0.24 seconds to non-healer defense or up to 24 HP to Restoring Light. Existing ownership, saves and progress are unchanged. The character/equipment panel shows the real class-specific window or heal instead of calling every relic bonus “Recovery.”
- Every cast still locks its origin, target and geometry when the warning begins. A miss gives the creature 0.75 seconds of visible pursuit at 1.75× its profile speed and makes its next warning 18% faster; a hit gives only 0.30 seconds at 1.35×. The next attack is freshly warned and locks normally—no last-frame retarget and no client-owned hit decision.
- No save field, snapshot field, RPC, item price, recipe, damage value or third-party asset changed. Existing Wayfarer tonics remain two Dawnleaf plus one Sunresin, consume exactly one durable item and restore up to 65 HP.

## Demonstrated locally

1. `tests/class_sustain_qa.gd` on source and the exact exported Windows-format PCK: all four class actions, cooldown/replay guard, no non-healer healing, Cleric group healing, Heartroot scaling, locked miss, visible pursuit, faster warned follow-up and timed guard passed.
2. Full source self-test and exact Windows-format data self-test passed all campaign/realm suites, including compact 1,192-byte four-player/three-cast snapshot and eight-resident hub paging. This is regression coverage, not a new scale result.
3. `supplies_qa.gd`, `action_bar_qa.gd`, `equipment_screen_qa.gd` and `battle_sense_qa.gd` passed in separate fresh save roots: exact tonic transaction and v12 reload, four-class HUD descriptions, class-specific equipment comparison, overlapping warning/dodge/immunity behavior.
4. `class_sustain_capture.gd` drove the exact Windows-format candidate data under Linux Godot using normal controls: created Warrior Rook, gathered two Dawnleaf and one Sunresin, brewed, approached a natural Rootguard, took real warned damage, consumed exactly one tonic, waited out its cooldown with deliberate dodges, timed Brace, killed the creature, earned Aether, regathered/brewed, exited and resumed the same Warrior with the second tonic and reward. The complete headless run passed; the final player journey is the recorded result.
5. `supplies_live_qa.py` launched the exact exported native authority behind isolated loopback TLS and a disposable v10 checkpoint. Exact Windows-format game data created Mage Aster, gathered/brewed, exited, cold-restarted the authority with a new certificate, restored the same v12 identity and tonic, took natural combat damage and consumed exactly one tonic. Final ledger retained the same identity and zero stock. Local loopback only, not two homes.
6. `release_announcement_qa.gd` on the exact PCK created Vesper, accepted/gathered a commission resource, exited/resumed and verified 3041 was cleared between sessions and re-advertised by the new local authority.
7. After concurrent grounded-creature-gait work landed, this milestone was layered onto branch head `14464e5`, assets were freshly imported, and the combined source plus exact combined PCK repeated the complete self-test. `creature_locomotion_qa.gd` also passed grounded interpolation, planted contacts, swing, stop/snap, fixed roots and intentional hover species alongside class sustain.

## Exact artifacts

- Combined branch-head Windows-format game data: 7,288,572 bytes, SHA-256 `be5c89a383635488557c708a0b2a71dddaa7ed5ec23274e434f688ac12ee7f42`.
- Combined branch-head native Linux authority tail: 7,288,576 bytes, SHA-256 `0c060c3dff06789ee2f61df9b0f2259c923719f73114e3fa9226a80fcb1f6e49`.
- Combined branch-head native executable: 83,116,552 bytes, SHA-256 `9d6ee1158499c74c9e10d04911334aeb8db45103fe4d63b7021f306e102a3130`.
- Candidate archive contains the combined Windows data, authority tail, pins, checksums and evidence; it is not a replacement launcher. Its checksum is recorded beside the Library copy rather than recursively inside itself.
- Machine-readable candidate pins: [`updates/candidates/3041.json`](../../updates/candidates/3041.json).

## Honest blockers

- Fresh screenshot capture was attempted but is blocked in this runner: AF_UNIX socket creation is denied, so Xorg cannot expose a display; Godot's headless renderer uses dummy texture storage and returns no viewport image. No earlier screenshot or concept art is substituted. The automated journey still ran the actual game data, but there are no fresh pictures for this update.
- The embedded Linux executable's bare `--self-test` exits 139 after the first two suites in this runner. The exact previous 3040 executable reproduces the same cutoff here. This is not reported as a pass. Exact Windows data completed the full suite, and the 3041 native authority completed the real supervised TLS create/checkpoint/cold-restart/restore path. Before deployment, isolate the embedded diagnostic or rely on a specifically documented server-mode health test plus immutable readback.
- The v12-compatible 3019 recovery was fully drilled against 3040. Since 3041 does not change schema, it remains the intended recovery candidate, but a fresh 3041 → recovery 3019 → 3041 cold drill is still required before promotion.
- No native Windows run, live host promotion, external-network latency test, two-home reconnect, client channel publication or sustainable hosting renewal occurred. This is not Steam-ready and not evidence of full-MMO scale.

## Player walkthrough after a coordinated future release

1. Open the existing invited launcher and press **Start Game**; it should patch automatically—no replacement launcher or server entry.
2. Enter Eldryth. Key 3 reads **Brace**, **Phase Ward**, **Feint** or **Restoring Light** for the selected class.
3. Gather two Dawnleaf and one Sunresin, visit a forge, open **I**, and brew a Wayfarer tonic.
4. Target a creature with Tab/click. The warning stays fixed; if it misses, watch the creature close the gap before its faster next warning. Dodge or time key 3 rather than orbiting forever.
5. After real damage, press 5. Exactly one tonic disappears and up to 65 HP returns. Exit, restart the launcher, resume the same hero and confirm rewards/remaining stock.
