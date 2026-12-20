# 0.30.66 — repeat-session TLS soak (December 19, 2026)

## Scope

No new game data, server executable, save schema, realm deployment or player data changes. A reproducible test adds sustained active movement/chat, gathering, cold restart, and identity/counter verification on the **exact already-live** 3066 client data/native Linux authority. The current hosted realm remains separate from this test. This is short measured loopback Linux evidence, not two external networks, native Windows, a Cloudflare load test or MMO-scale evidence.

### Test

```bash
python -B tests/session_soak_qa.py /path/to/exact-3066-authority \
  updates/windows/game.pck /new/isolated/output --rounds 3 --seconds 30
```

1. Seed four disposable v14 profiles and generate private test-only passes and TLS certificate. Preserve campaign fixtures via byte hashes.
2. Four independent clients sign in concurrently from separate user-data homes, select their same named heroes, see all four avatars and verify prior advancement, ownership, commissions, inventory.
3. Walk to separate nearby real starter herb nodes; collect each personal reward through E and confirmed server state. Every player moves, sends/receives realm chat and checks link, roster, HP and stock for six active intervals (five seconds plus movement each).
4. All four cleanly exit behind an authoritative chat barrier. Close and restart only the isolated native authority using the same durable DB; repeat with the same client homes and names.
5. Compare **complete** v14 profiles after each round plus byte-identical campaign files and nondecreasing world/personal fog. Sample the native authority's Linux /proc peak RSS and CPU ticks only; exclude clients, supervisor and hosted infrastructure from these metrics.

Initial fixture failed because all clients selected the same intentionally shared herb node, so only one gathered and the others could not reach the chat barrier. Fixed the test to use four separate legitimate starter herbs (two Dawnleaf and two Sunresin). This did not change actual gameplay or resource ownership. Crowded-node pacing remains a future gameplay consideration.

## Result

- 12 successful sessions over three rounds, four concurrent actual TLS clients each round, two cold restarts, three distinct acknowledged herb units per hero; preserved all other v14 fields and campaign fixtures with no fog rewind.
- 28 authoritative realm chat messages per round, each observed by all four clients: 24 active interval messages and four completion messages. 72 successful active client intervals.
- Exact package SHA-256: `7d8663a62469b945217f31efd7692b87a382ada21facc59463b61341387f41ab`; exact authority SHA-256: `e50771a80fa1699525cee3b915e7a7ad4fd3ed5ce8566c178926d069e3b19c5a`.
- Native process peak observations (not an average, and not host billing/performance):

| Round | Clients | Elapsed (s) | Peak RSS (KiB) | CPU time (s) |
|---|---:|---:|---:|---:|
| 1 | 4 | 56.34 | 223048 | 4.22 |
| 2 | 4 | 58.02 | 222576 | 4.60 |
| 3 | 4 | 52.16 | 222940 | 3.68 |

Wall time including initialization/restarts: 173.98 s. Short active soak only. The test now refuses mismatching native/client artifact pins before starting and isolates the per-client cache as well. Mismatched executable rejection passed before creating the output directory; final pinned harness passed one extra four-client 10-second active round (27.85 s active phase, 29.16 s total, 223324 KiB sampled peak authority RSS, 2.16 s authority CPU) in a new disposable database. Full exact 3066 campaign/realm self-test also passed with no script errors.

## Read-only live observation

December 19 9:59 PM Pacific: public /health HTTP 200 ready; private occupancy heartbeat 2026-12-20T05:59:51.964Z reported ready, build 3066 and no active sockets. Container metadata confirmed same instance running since 2026-12-20T05:06:52.484Z, .25 vCPU / 1024 MB / 4000 disk, deployment Worker 48 `8a3a885a-baea-41f0-85ae-1008a0081d36` at 100%. Promotion intent is closed. No production login, save write, service restart, access change, new spend or live candidate promotion. Prior live 3064 Worker 47 stays compatible recovery. The Windows feed still matches 3066.

Graphical capture was attempted again with exact published data, isolated home, Godot compatibility renderer: X11 display unavailable, fallback Wayland cannot connect, exit 1. No fresh game image or native Windows screenshots. The owner-only design portal is reachable; revision 2 of U-X13 is separately published there pending approval, and the approved Beacon model's isolated preview remains pending. No art was incorporated into release 3066.
