# 0.30.40 — progression-safe authority recovery

December 19, 2026 (Pacific). This is a **recovery milestone for the unchanged 3040 candidate**, not a new Windows client or production deployment. Published Windows channel remains 3039. Read-only Cloudflare management metadata at approximately 2:46 PM Pacific confirmed version 15 (3019) at 100%, named instance stopped at 2:23 PM Pacific. No health wake, network/access policy edits, live saves/seats, external spend, new hosting or main-branch changes. The original test expiry of 3:22 PM Pacific remains unchanged.

## Code and exact artifacts

- `hosting/cloudflare/fallback/3019-v12.patch` reconstructs last deployed 3019 gameplay with storage-only v12 compatibility against tree `56a0ac5398b2aa5430aa997c2892265a667b5d20`. Existing v10/v11 records are not eagerly upgraded. Existing v12 XP and ranks are immutable during recovery, new heroes get zero XP/ranks, and a write dropping any existing hero or changing advancement is refused. All other old quest, supply and reward operations remain available. Fallback does not advertise 3040's XP capability: no fictional levels, no training, and no catch-up XP for recovery-era commissions. Resume 3040 to earn XP again.
- `scripts/prepare_v12_fallback.py` applies pinned patch in a new directory and refuses overwrite. Exported with Godot 4.8 using the pinned native engine template. Exact recovery native tail 6,129,264 bytes, SHA-256 `a9843a1de90ba078e8eef39ca7d0c133f074d03dccc81101aa4ed81e54f1bdf7`; reconstructed executable 81,957,240 bytes, SHA-256 `89d1d0a9323ed646cce4e2fd62a65092c211585283b5ab30ceee5156f6d80ee1`. 3040 Windows data and native authority hashes unchanged from [3040 advancement](3040-realm-advancement.md).
- Candidate/recovery descriptors are separately pinned, with 11/9 exact immutable parts. `scripts/prepare_progression_host.mjs` validates all three pack inputs, assembles locally (no deployment), writes two seven-module sets with identical v12 validation and distinct checkpoint keys, and reads back each chunk. [Full local hash receipt](3040-recovery-artifacts.json). Do not use the ordinary 3019/v11 Worker after any v12 write. Existing published channel and strict release guard intentionally remain 3039: the guard rejects source build 3040 until matching publish.
- No new visual assets or license changes; existing original assets and commercial-compatible credits preserved.

## Actual verified player/session drill

Both Aster (Mage, people index 4) and Briar (Warrior, people index 2) are separate disposable test accounts, never real player data. Real 3040 exported Windows-format PCK loaded in Linux Godot; exact 3019, 3040 and recovery 3019 Linux authorities launched from independent fresh homes and certificates over loopback TLS. Actual Start Game/sign-in, character creation/selection, walks, E interactions, forge/delivery, skill training, exit and resume; no fabricated player results.

| Phase | Aster | Briar |
|---|---|---|
| Actual 3019, schema 11 | Created; gathered Dawnleaf | Created; gathered Dawnleaf |
| Candidate 3040, schema 12 | Two completed commissions, 130 XP, level 2, weapon rank 1 | Zero XP; unchanged stock |
| Cold 3040 restart | Same trained rank and XP | Same separate identity |
| v12 recovery 3019 | Third completed commission and its Aether; XP/rank retained but hidden/paused | First completed commission and Aether; XP paused |
| Candidate 3040 again | Three commissions, 130 XP, rank 1 | Two commissions, earns new 65 XP after forward |
| Final independent cold 3040 restart | 3 commissions/Aether, level 2, 30/200 XP toward next level, weapon rank 1 | 2 commissions/Aether, level 1, 65/100 XP, no rank |

Every phase verifies unchanged identity, race, class, prior equipment and story fields, supply stock, quest count/reward consistency, schema monotonicity and retained world/personal fog bits. Each test uses a fresh disposable profile set; clients are sequential, not external/home concurrency. The rollback UI correctly reports mastery unavailable, and the same Aster's rank reappears after returning forward. Briar's XP does not leak into Aster's rank.

## Tests
1. `tests/progression_recovery_store_qa.gd` on reconstructed recovery source: v11 writes, valid v12 open, reject XP decrease/increase/missing fields/dropped hero/nonzero new profile, reject training, zero-XP new account, old hunt/material rewards, malformed v12 file unchanged. Passed.
2. `tests/progression_tls_qa.py OLD_ELF CANDIDATE_ELF WINDOWS_PCK --fallback RECOVERY_ELF --pictures NEW_SHOT_DIR`: seven supervised cold phases above with actual TLS and SQLite durable state, both identities and rewards preserved. Passed. First graphical admission attempt timed out at selection; explicitly settled title rendering before handshake in the isolated QA harness, complete rerun passed without changing shipped game or weakening admission. Five fresh 1280x720 actual screenshots inspected: recovery paused Aster, mastery restored Aster/Briar, world Aster/Briar. Software OpenGL, dummy audio, not a native Windows run.
3. `tests/progression_state_qa.mjs`, `tests/progression_snapshot_qa.py`: v12 caps, funding, monotonic state, backup/restore, corrupted/stale checkpoint rejection. Passed.
4. `tests/progression_host_stage_qa.mjs WINDOWS_PCK CANDIDATE_TAIL RECOVERY_TAIL`: exact staged pair, corrupt each input independently and refuse existing destination. Passed. Existing `host_pack_qa.mjs` rejected five missing/corrupt/header/oversize/truncated fixtures before state access.
5. `tests/cloud_worker_qa.mjs ORIGINAL_GZIP --staging STAGE/candidate` and `--staging STAGE/recovery`: exact staged Worker modules and actual pinned runtime gzip + exact parts on Node 24 with local Cloudflare runtime substitutes; v12 preservation, monotone rejection, private archive verification, admission/seat isolation, fenced generations, shutdown/expiry and missing part guards passed. Not deployed Cloudflare evidence.
6. Full recovery source `--self-test` passed. The exact native recovery **bare `--self-test` diagnostic exits 139** after the first two checks, matching the original unmodified historical 3019 native binary under the same conditions. This pre-existing native diagnostic limitation is not a successful exported self-test; the real supervised dedicated TLS paths passed. Prior 3040 source and exact Windows data self-tests passed in the advancement milestone, unchanged here.
7. Repeated the complete seven-phase two-identity TLS drill using `--worker-vault PINNED_ORIGINAL_ELF` instead of SQLite supervisor. The real `host.mjs` verified original engine prefix, streamed exact pinned tail, reconstructed the expected executable, spawned the actual Godot authority and forwarded each checkpoint to the exact JS v12 `advance` validator with file-backed local vault substitute. All seven phase/identity/inventory/fog/XP assertions passed again. This is actual native authority + host bridge with a **local substitute**, not managed-container execution or independent networks.

## Operator acceptance after authorized deployment
Use the same existing root launcher; do not install/run a fallback authority on a player PC. Start Game → select existing hero → walk to steward and complete commissions or eligible hunts/crafting → observe XP and K skill point at level 2 → train and exit/resume. The launcher's automatic patch should deliver 3040 after the coordinated release. Two real external Windows clients must both enter the same running independent host and reconnect with their original progress before claiming success. Existing hosted 3019 does not implement XP. Next major gameplay slice is class-specific sustain, useful crafted potions, fair enemy pursuit and dodge timing, not more visual-only polish.

### Fresh actual screenshots (saved with milestone)
- `RadicalOrigins-0.30.40-Recovery-Paused-Aster.png` — SHA-256 `d88a776902e9edb0dd5a2c1b98065dc7d0c16adbaf6f38da8f3aef63413ee815`
- `RadicalOrigins-0.30.40-Recovery-Restored-Aster.png` — SHA-256 `e163e94fab1238ed2c807965d6dd608f13f198fa3bcf8e2f5c8afdffab284071`
- `RadicalOrigins-0.30.40-Recovery-Restored-Briar.png` — SHA-256 `1b22552aa2ffea454f471f42fbdeeab01ab16eea286041c0d4e0184c5c321043`
- `RadicalOrigins-0.30.40-Recovery-World-Aster.png` — SHA-256 `ed4d485d61a9d5547bea55d509ca079add4b0767ccd5a558790bbc97e267a6e3`
- `RadicalOrigins-0.30.40-Recovery-World-Briar.png` — SHA-256 `fbe2b62dec88e6681aa4247969dbd3dd4776a848b4388626647cd518f348421a`
