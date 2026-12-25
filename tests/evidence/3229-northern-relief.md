# 3229 — Northern Relief Network

Status: staged exact candidate, not yet live. Parent 00113ddb88947380794b382d5ec62fe3d9bc7402 (3228 Field Salvager Sweep).
 
## Player-facing change
Three personal connected three-stage camp journeys: Astra’s Signal Ledger at Northroad → Tor at Longwatch (northern supply fork, Northreach Breaker, high trail), Tor’s Relief Line at Longwatch → Lyra at Westwind (Mystic Forest relief junction, Timberback Wanderer, western approach), Lyra’s Last Lantern at Westwind → Nim at Embertrail (Westwind Revenant, missing caravan trail junction, lantern bend). J → Available, select and Track, reach the named sender and Y, follow each objective, give Y at the recipient. F2 advisory plan; friends accept, survey, contribute to hunts and claim individually. Rewards per hero 5/6/7 Aether, 320/360/420 XP, supplies [3,3,1]/[4,3,1]/[3,4,2] in leaf/resin/tonic order; normal combat rewards separate. 22 total camp journeys. No art or durable schema change.

## QA
- 276/276 focused checks on each of recovered editable source, exact native pack, exact bridge mounted embedded-flow harness. Two heroes walked all three routes (25,927 authority movement ticks), three named hunts (123, 118, 91 combat ticks), six individually earned deliveries; actual client J Track/Y interactions. Nearby passive accepted observer denied combat credit. Legacy 19-row exact packet, malformed packets, capacity, expiry, failed-write rollback/retry, direct replay, cold v17 receipts. Intentional failed-write injection generates error log; test verifies denial and recovery. Initial test harness hostile approach used trade-road guidance and oscillated on approach; final harness used normal direct hostile approach with local collision path, no navigation code changed. This is simulated authority movement, not physical Windows play.
- 1,076/1,076 prior checks per exact surface: 274 signal relay, 206 homeward, 189 camp passages, 154 camp circuits, 47 first journey (9,019 walk ticks), 120 economy, 47 salvage sweep, 39 field refit. All completed exit 0. No audio tests.
- Exact reconstructed native candidate → 3228 → candidate three isolated v17 checkpoint/TLS WebSocket upgrade probes passed, unchanged ledger. Prior probe logged a disconnect-related mbedtls/closed WebSocket send; did not break checkpoint or upgrade verification.
- Restored retained 3128 archive plus 101 pinned patches; 303 non-asset, non-cache game files exact. Previously missing raw editable assets not substituted. 400/408 native resource entries identical, only eight compiled scripts updated; flow 97/105, bridge 6/8 identical. Six graphics packs remain unchanged. 77 staged immutable R2 chunks read back byte-for-byte (5,034,280 bytes). Exact Worker seven complete modules read back, only build pins changed; eight inherited bindings, runtime exports/containers, compatibility and handlers unchanged.
- No fresh game screenshot: graphical Xorg startup could not establish a listening socket. No new visual assets shipped and no rendered quality claim. Independent physical Windows/two-home WAN, GPU, Steam, measured MMO scale are unresolved.

## Exact pins
- Source patch SHA-256 87f8c5120495551eda09c98694a5ba239345a61cb3cecb79fb7cd6b0bc53194f
- Native PCK 8bc2e954734a82410320a6a083679732862f844eab9af97505f1777b04f63258; executable ff26bace5899519882814f71c9aa833774c0b61c2af84811a18e10225c46a285; appended segment 26dd11b9694cee354b6ccd43eea4c4ac5644c6dfd49a9e31e8f2c65f20b39f02
- Windows embedded bridge c7a89c99c8d4ed783664471c320f5f499e461bbf773c033050123925b1aa6189; flow 2269e1c61c0e74d7bfe06e53a080bc0fbb93c6178dd4ef02bdd5a16896b064e5
- Candidate Worker version e28f3232-8766-4763-a2bd-2b1c78394b6a, uploaded but not deployed.
