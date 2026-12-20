# 0.30.67 — approved Capital Beacon geometry compatibility candidate
December 20, 2026 Pacific

## Scope
The owner explicitly approved the world concept v1, Capital Beacon model v1,
and the separate isolated and in-world placement previews v1/v2. The exact approved
original GLB is unchanged. The candidate imports the approved placement from
the isolated review (50.2 m tall, 18,416 triangles, one mesh/eight material
surfaces), blends terrain within 52 m, and shares the same authoritative X/Z
walk/collision rule for all four stairs, promenade, and solid sanctuary.
It preserves movement escape paths for prior positions inside the new footprint.
Other regions, quests, recipes, class progression and durable v14 schema are unchanged.
No unapproved design is installed. U-X13 motion preview v2 is now approved;
its production fitting remains separate. Mitpal model v1 rejected, revised
model v2 pending as of this run. All six concepts approved. No raw private
review data copied here.

A changed geometry requires compatible clients. The candidate sends the existing
reliable release announcement to pending realm peers *before* admission.
A current client chooses join version 26 for a compatible authority. Legacy
clients receive clear launcher-update guidance and are refused before profile
lookup, creation, deletion or map mutation. For exact 3066 recovery, a new
client waits at most 2.5 seconds for the early announcement; if it never
arrives, the original join version 25 is used and the Beacon is disabled.
The ordinary trial protocol and post-join snapshot schema are unchanged.
No new RPC method or persistent schema. Client-side flag is reset on exit.
This compatibility decision deliberately requires restarting an already-open
old application to patch; the existing launcher remains the normal entry.

## Exact exported Windows-format data (not native Windows)
Candidate PCK SHA-256 `dfa3c2c2379fa7f6a51795d507994728c3e966b40ef87871def1c190fe3df919`,
8,024,512 bytes. Godot 4.8 on Linux. Original approved GLB SHA-256
`a31934a8f35cb145cf98e703f29cfe1bce05ca16d50b79c715ddd2aba3184154`.
Source patch applied cleanly against exact base commit
`27e7cf4dc52b7957597752b6b97d731fa7b6761c`, then independently reconstructed
game directory compared byte-for-byte against tested source (excluding .godot cache).
No change to live game source/pins in this evidence commit.

- Full exact pack `--self-test`: all campaign and realm suites passed,
  including seven regions, all classes, combat, crafting, rewards, and reload.
  No script errors or warnings.
- Exact pack placement review: 18 checks passed including all four real stair
  approaches and descents, ground elevation, solid sanctuary, bounded visual
  clearing, old-position outward escape, swept collision and distant terrain.
- Exact pack: eight separate loopback ENet clients; ninth denied; four-person
  instance cap, three-zone split and return, 24 chats, fixture integrity passed.
- Actual supervised loopback WSS test using separate Godot processes running
  exact prior/candidate **data packs on Linux**, NOT the official native ELF
  or the actual Cloudflare service; 5 phases:
  1. Both existing disposable identities admitted by exact 3066.
  2. Exact 3066 client refused by candidate, with patch guidance and no ledger
     or map rewind.
  3. Two concurrent candidate clients join candidate authority, each sees the
     Beacon node and both heroes/chat.
  4. Candidate clients enter exact 3066 authority after cold recovery; Beacon
     absent, both identities/gear/XP unchanged; Rook earns a new Sunresin.
  5. Candidate re-forward admits both heroes with Beacon, complete v14 profiles,
     new Sunresin, exact campaign fixtures and monotonic fog. Full ledger
     equality asserted after every phase. No script errors.
- Existing 3066 launcher source with isolated temporary HTTPS feed installed
  the exact 3067 pack, then a second launch confirmed up-to-date without
  downloading again. The temporary fixture changes only origin/certificate,
  not update validation. This is Linux engine testing, not native Windows.
- Both actual graphical game launch and capture blocked: X11 unavailable,
  Wayland fallback cannot connect, exit 1. No screenshot claimed.

## Reproduce
Use a new checkout/working copy (do not change current live pins):
```bash
git apply --check updates/candidates/source/3067-beacon-gate.patch
git apply updates/candidates/source/3067-beacon-gate.patch
cp updates/candidates/artifacts/3067/capital-beacon-v1.glb game/assets/world/
godot --headless --editor --path game --import
godot --headless --path game --export-pack "Windows Desktop" /tmp/NewBeaconGate.pck
sha256sum /tmp/NewBeaconGate.pck
# Compare against pinned candidate; do not republish changed bytes as 3067.
python -B tests/beacon_gate_tls_qa.py updates/windows/game.pck /tmp/NewBeaconGate.pck /tmp/new-beacon-tls-output
```
All QA uses a newly created data/cache/config directory. The Windows review ZIP
contains the exact approved placement scene and candidate pack plus prior MIT
Godot runtime and notices; it launches the offline review scene directly,
not the production sign-in. Extract separately and run Start Beacon Review.cmd.
It is saved in the owner's Library. No native Windows execution was available.

## Hosted health and release gate
2026-12-20T08:04:51.911Z private fresh heartbeat: ready, native build 3066,
no active sockets. Public /health HTTP 200 ready at 08:05:13Z. Worker 48
`8a3a885a-baea-41f0-85ae-1008a0081d36` 100%, deployment
`373d6921-390d-446c-a263-901fb1e8d9b2`, same named container running
continuously since 05:06:52.484Z, .25 vCPU/1024MB/4000 disk. Promotion marker
closed (expires 0). No new spend, live maintenance, access changes or player
data use. The current launcher remains 3066.

Local exact original pinned native-export template not present (Godot editor
available, export_templates empty); no candidate Linux executable or native
digest generated. Reconstruct the original hash-pinned private R2 runtime,
build embedded export, run exact native upgrade/recovery/forward tests and
compatible old/new launcher tests, then independently stage immutable native
artifacts/Worker. Recheck latest branch, active-socket heartbeat and promotion
intent, then follow guarded idle promotion only after all pass. No native
artifact staging/promotion attempted this run. No two-home Windows or Steam
claim, no MMO-scale claim.
