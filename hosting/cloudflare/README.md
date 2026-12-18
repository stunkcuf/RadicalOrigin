# Eldryth hosted entry • 0.30.2

The connected account was inspected on December 18, 2026. It had a private staging bucket, no container applications and no Eldryth Worker. No online endpoint has been issued. Keep HOSTED_ORIGIN empty until a verified service exists. Do not route users to an unclaimed hostname. A configured hosted origin takes priority over any adjacent LAN file. The QA script supplies a loopback origin in memory only.

## One entrance for all players

admission.mjs accepts HTTPS WebSocket upgrades at the root from native clients. It validates a separate gateway token against the secret ELDRYTH_GATE_HASHES before requesting the fixed ELDRYTH binding named eldryth. The forwarded headers exclude cookies and the token. The authority separately checks the player's pass and refuses a second active instance of the same character. Never log request headers or private pass material. Gate credentials are reusable and require rotation support and rate limits before release.

The lookup request uses a reserved negative people value and empty name only in an authenticated TLS session. The server responds privately with the saved hero card and ends the lookup without adding anyone to the world. Enter performs a fresh lookup without creation privileges. Missing and changed characters fail closed. Network recovery keeps the original identity and bypasses the character screen.

## Reproduce locally

Use the matching Linux export and Windows data pack, Godot 4.8, Node 24, Python and OpenSSL from the source tree. The following test generates disposable passes and certificates. The Node adapter binds exclusively to loopback and uses real TLS in both directions. It substitutes a local transport for the Worker runtime and the Durable Object binding. The test checks rejected and duplicate passes, one fixed destination, selection and restored progression after a restart. Omit the environment flag to run against the authority directly.

```sh
ELDRYTH_QA_GATE=1 TEST_R2_CONTRACT=1 python3 -B tests/secure_qa.py updates/windows/game.pck --authority "$LINUX_EXE"
```

## Release blockers

The admission module is a component, not a deployable realm. The next step is to bind a single named Durable Object to a tested server container and commit durable world data outside its ephemeral disk with a single active writer. Verify shutdown, recovery and cost controls in isolation. Docker, Podman and a Windows runtime were unavailable for this milestone. No public listener, DNS or live access change was made. Verify independent Windows players on separate networks and their saved progress after reconnecting before announcing access.

## Earlier recovery work • 0.30.0

## 0.30.0 • Private Linux checkpoint supervisor

Run on Linux with Python 3.10+ and an exclusive persistent local filesystem. Keep all files private. Preserve the unmodified stopped-world snapshot and credentials separately. Use only an approved copy of a v10 secure loopback realm. Never start an old server on the source data while playing on the imported world.

1. Stop the original server. Use scripts/realm_snapshot.py backup with the private user-data folder and a new snapshot path. Inspect and preserve the result.
2. Import once. This refuses an existing database. Reuse that database on every boot. The credentials directory must contain eldryth.crt and eldryth.key. Never bundle them with the client.
3. Start the supervisor. Stop it with SIGTERM after players leave. Export to a new private snapshot while stopped. Test restore in isolation before relying on a backup.

```sh
python3 scripts/realm_live.py "$STATE/realm.sqlite" import "$STATE/seed.snapshot"
python3 scripts/realm_live.py "$STATE/realm.sqlite" serve "$AUTHORITY" "$CREDENTIALS"
python3 scripts/realm_live.py "$STATE/realm.sqlite" export "$STATE/new.snapshot"
```

Each boot reconstructs a private disposable runtime from verified records. A local lock excludes a second supervised writer. A fresh ledger entry and its blank map are committed together. Godot stages the existing ledger, world and individual fog records one at a time. The supervisor checks the sequence and contents, commits with SQLite synchronous FULL and returns a matching acknowledgment. A missing or out-of-order acknowledgment stops writes. A failed boot never initializes a replacement world.

Recovery is per file. A map checkpoint and a reward can land in separate transactions. An unacknowledged change may already have committed, so the client looks up its hero again and never replays input. The authority waits synchronously for writes. Measure stalls before increasing population. Flock only protects a single filesystem. The bridge needs durable storage outside the container and cross-host fencing before deployment. A database inside an ephemeral container would disappear along with the game.

Run the following checks from the source root with new isolated test homes. The crash drill uses SIGKILL only on its own child authority after both test clients observe progress. It restarts the supervisor from the same database with a completely new game home.

```sh
python3 -B tests/live_store_qa.py
python3 -B tests/crash_qa.py "$WINDOWS_EXE" --authority "$LINUX_EXE"
```


In the local crash drill, both clients automatically returned after the first retry met an offline server. The operator restarted from the same external SQLite file. A stopped copy of the earlier disposable R2 test snapshot also survived an import/export byte for byte. The 0.30 tests made no new live storage transfers. No Docker or Podman runtime was available for container verification.

Deployment still requires off-machine durable commits, exclusive ownership across hosts, secure admission, verified cost controls within the shared account and separate Eldryth resources. Keep existing domains and applications untouched. A running independent host and two actual Windows connections from different networks remain unverified.

## Earlier Cloudflare storage test • 0.29.0

The goal is one persistent authority. The current private Linux executable runs headless on loopback. No public listener, Worker route or game endpoint has been deployed. The game does not connect to object storage. Keep the server, fingerprints, snapshots and signing material out of player packages.

## Private staging

The private R2 Standard bucket radical-origins-eldryth-staging is reserved for disposable verification in the shared Cloudflare account. It uses the western North America location hint. The managed domain is disabled and there are no custom domains. Never point the live realm at the QA object. Keep other applications and their domains unchanged.

Use Godot 4.8 to export Windows Desktop and Linux Desktop. The latter also runs the dedicated authority. With Node 24, Python 3, Godot 4.8 and OpenSSL installed, run the following with absolute paths.

```sh
TEST_R2_CONTRACT=1 python3 tests/secure_qa.py "$WINDOWS_EXE" --authority "$LINUX_EXE"
```

For an optional external storage test append `--exchange "$NEW_DIRECTORY"`. Wait for the prompt. Transfer out.snapshot to a unique private staging object. Download that object to a temporary file and rename it to in.snapshot in the exchange directory within 240 seconds. The harness checks exact bytes, restores only into a fresh directory, replaces the test certificate, and verifies both logins. The independent Node test uses an in-memory binding for snapshot.mjs and covers missing data, checksum failures and stale revision rejection. No Worker endpoint is provided. The binding requires a preexisting snapshot.

## Limits

scripts/realm_snapshot.py backs up a stopped loopback TLS test realm only. It checks the local UDP writer guard. A checksum detects corruption and cannot authenticate untrusted files. Do not import untrusted snapshots. Keep the backing store private. Never overwrite a running realm. Use restore only to create a new directory. TLS keys and certificates must be supplied separately.

A shutdown backup cannot protect writes made after that backup. Before container deployment, commit live world changes outside the container before acknowledging them, fence stale writers, recover safely after abrupt loss and test billing limits including egress. Validate admission and abuse protection before enabling public access. Next validate the container image in isolation. Only announce internet play after two native Windows clients on distinct external networks can join, play, leave and reconnect with the original progression through an independent host.

## Recorded storage drill

The native Linux export SHA-256 was `032078c62ac4fc8c7d966f76f3f6390842fda2a9f3a19817342bf5d3e2ae0d7f`. Two Linux Godot clients loaded the Windows embedded pack. The 2,133-byte disposable snapshot went through the real R2 object API and back with SHA-256 `d4ec563c0b3a066e149565cefb5bf636d7fecdd3aa220d5c26d9cd486cfb168c` in both directions. The authority restarted from the returned bytes. Both clients signed in from new data directories. The game processes used one Linux computer. Only the storage transfer used Cloudflare. No player pass or TLS private key went into the object. No automated backup, live write or container wake-up has been demonstrated.
