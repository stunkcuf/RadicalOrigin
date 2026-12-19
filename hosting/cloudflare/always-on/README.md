# Persistent Eldryth production host (24/7)

**Operating policy, requested December 19, 2026 (Pacific):** keep the existing private multiplayer realm available continuously. Never intentionally stop the host at a test deadline or merely because no player is connected. No forced reboot or active-player interruption for development. Use isolated saves and an isolated authority for candidate/recovery testing; coordinate any unavoidable maintenance. Do not add products, change the instance size or public access policy, or reset the realm.

## Production observation

- At 3:08 PM Pacific, hosting-only Worker **version 16** (`d3c2ce72-e08b-43ed-8cfb-1f65db961715`) was safely promoted at 100% while the named instance was stopped. Deployment: `48a2600c-bd97-4117-9faa-c507ec0041c6`.
- Gameplay authority remains **3019**, Windows channel remains 3039, and 3040 is a separately tested candidate. All seven uploaded modules were read back byte-identically. Only worker.mjs and host.txt changed. Existing Durable Object namespace, private checkpoint bucket, runtime/container declaration, all six secret bindings, and route/preview policy were retained. The two legacy nonsecret timed-test bindings were intentionally removed.
- Cron readback: `*/5 * * * *` (independent maintenance/alarm backstop). Container start observed at 3:09:08 PM Pacific, running with one active instance. Read-only public health returned HTTP 200, body `ready`, at 3:10 PM Pacific. This confirms hosting and application health, not native Windows reconnect or an uninterrupted 24-hour endurance test.
- Do not promote ordinary older timed Workers as rollbacks. Candidate and v12-preserving recovery Worker module sets must implement and verify the same persistent lifecycle, without substituting 3019 state validation for v12.

## Exact 3019 lifecycle patch

[3019-live.patch](3019-live.patch) applies to the exact version-15 served Worker modules, not the development branch's newer v12-aware modules. Apply equivalent lifecycle changes to the active candidate and recovery host code preserving their distinct schema guards.

- Remove TEST_END and PROBE_END gating, session-only leases, and host process expiry timer.
- Set six-hour supported inactivity timeout whenever the instance starts or a running DO reinitializes. Refresh it using a one-minute durable alarm and five-minute Cron; do not destroy a running container, even when the health probe reports unhealthy. A genuinely stopped instance restarts using fenced, verified current storage.
- Keep public health read-only, return 200/ready or 503/offline; deny invalid invitations exactly as before.
- Store lifecycle state and last stopped/unhealthy/startup-failure incident separately inside the realm DO; emit transition logs without player information. Monitor instance start time/health on each development run and report unexpected restarts. An unexpected platform stop is not proof of a game crash.
- Missing existing state, invalid checkpoint or seat mapping fails closed; no initial seed, no automatic stale restore and no replacement identities.
- Current hosting cost is usage-based (no new product or subscription). At existing basic container size, estimated approximately $12–$25 for 30 days of uptime including Workers Paid base at maximum varying active CPU usage, before additional shared account resources and possible overages. 31-day/full CPU usage may slightly exceed $25. No confirmed invoice/billing access.

## Reproduce isolated regression

Retrieve the exact served version-15 modules into `before/` and copy into `after/`. From `after/`, apply `patch -p1 < ../3019-live.patch`. Put `qa.mjs` beside these folders and run `node qa.mjs` with Node 24. The QA mocks Cloudflare storage/container APIs and never opens live characters. It checks expired timer ignored; scheduled boot without players; recurring alarm; timeout set; healthy idle container not restarted; unhealthy incident recorded without deliberately killing; stopped container recovered with unchanged hero, seat, checkpoint, and generation fencing; absent state cannot seed; invalid invite denied. Syntax checks passed. Managed platform restart behavior must be measured in production without forcing a shutdown.

Exact module SHA256:
```
abbc6ad9de4de83ac1a80a338725aabb7129fd61ba17dd9d3b0ec9ca365c57c5  before/admission.mjs
9059a10eb712f86d010dc8cf4985c6065c303f5dc278f02fa9656e7eca694665  before/build.mjs
cdb788eb48f97881a89b6416d8ec961251de6ccbd38d9e9408e6253ae310a8ba  before/checkpoint.mjs
8d0555cb5c0814c20ecf7adbce9e940c3b702777c854f86bf77ee46f0fe59a8c  before/entry.mjs
2a10cde27c1ae8e4a4f3a8d7d27b37e8dab4017ef91ebcf0fdc98fb745dcb0e2  before/host.txt
1505c03d7a701ddaa7f9a2884935cf5ec6b4e926110fc5eff3eb33363787fdbc  before/state.mjs
cae7b3027f1943b87b8598d519838a3f9b0335376ed02a49570c1137c9840693  before/worker.mjs
abbc6ad9de4de83ac1a80a338725aabb7129fd61ba17dd9d3b0ec9ca365c57c5  after/admission.mjs
9059a10eb712f86d010dc8cf4985c6065c303f5dc278f02fa9656e7eca694665  after/build.mjs
cdb788eb48f97881a89b6416d8ec961251de6ccbd38d9e9408e6253ae310a8ba  after/checkpoint.mjs
8d0555cb5c0814c20ecf7adbce9e940c3b702777c854f86bf77ee46f0fe59a8c  after/entry.mjs
b494f1863a864a589528e63f162a4ba10e0b2ae5fd7889a8f3cc6d921c779583  after/host.txt
1505c03d7a701ddaa7f9a2884935cf5ec6b4e926110fc5eff3eb33363787fdbc  after/state.mjs
5ee142c252c87162da3a6392dbd9fe2a77bb18ee9082762b255da336c5ed64d7  after/worker.mjs
```
