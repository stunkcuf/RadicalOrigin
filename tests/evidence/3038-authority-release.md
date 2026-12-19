# Eldryth 0.30.38 authority release evidence

Verified December 19, 2026 Pacific. Local release candidate plus read-only hosted metadata; no live promotion or player-data access.

## What changed

- Updated the independently pinned Cloudflare authority descriptor and tracked Linux authority tail from 3033 to the exact current 3038 Windows channel. The client pack and Linux native export remain separately hashed; both advertise build 3038.
- Recovered the original production runtime from all 51 existing private immutable chunks. Concatenated gzip SHA-256 `3b33a7a02f85d82037f3da878efe90e97f9887bd1a043521c1bc5d83a9a1f744`; decompressed production executable SHA-256 `e9698110dde51053067832e82d24a9a0fda2e494f4f1dd1ff481ada70f071728`.
- Reproduced the exact historical 3019 authority SHA-256 `e8ea6cde2efa357b57e5bb0b740fbf8d37c2b7317a78868035e3069e2ee874b0`, then exported the current project with Godot 4.8 and the recovered official template.

## Exact candidate

- Windows game pack: 7,267,916 bytes, SHA-256 `33ffb54b5d8abb2a60f7d31b6ee9ae3f615115b3a0709104e7b47de544256eb6`.
- Linux native tail: 7,267,920 bytes, SHA-256 `c9b19fc6abd5607a02b217d8a1e86b4a2ee07b0ca120186fe0b46f3003954264`.
- Reconstructed native authority: 83,095,896 bytes, SHA-256 `9510a96d40742776cf648dbb12b765ab12b37477ad4d8ae6be1c921e4b390a57`.
- Local staging produced eleven immutable parts and a manifest. Nothing was uploaded.

## Tests

- Release identity, malformed release rejection, native/client pin independence, admission, checkpoint/archive, host lifecycle and pinned Worker reconstruction passed. The Worker fixture rebuilt all 51 original runtime pieces plus eleven current authority pieces; corrupt, truncated, oversized, wrong-header and missing packs failed before state access or authority execution.
- `loot_live_qa.py`: actual 3038 → unchanged 3019 → 3038 native TLS cold recovery. Candidate combat created personal resin and E committed it; 3019 reopened the same hero and accepted a commission; forward recovery retained that identity, resin, Aether and commission under unchanged v11.
- `crash_qa.py`: two independent local client homes joined a managed-host bridge. During a silent gateway interruption stale input was blocked and both sockets recovered. After SIGKILL, a fresh 3038 authority restored their fixed meeting point, resumed the accepted commission and automatically rejoined both profiles. The persisted vault retained personal story, hearth, camera and ore. This is not an external-network or native-Windows test.
- Exact exported Windows data completed its full headless self-test. Direct `--self-test` on the reconstructed native export printed its two model passes but exited 139 during shutdown after `/tmp` copy errors; the normal native managed-host path and TLS gameplay completed. This standalone diagnostic remains a release investigation item, not a claimed pass.

## Hosted observation and boundaries

- Read-only Cloudflare metadata still shows deployment `02889026-01cb-49d6-8a35-91aa52678281` / version `804cfc41-349b-45f8-b5c5-259f472ef85d` (build 3019) at 100%. The named application reports no active or starting instances and current container usage is zero. All 51 original runtime objects remain present.
- No live tail was staged, no Worker version was created, no instance was woken and no checkpoint/player content was read. Existing identities, namespace, bindings, route, access and December 19 3:22 PM Pacific deadline remain unchanged. 3016 remains the last positively game-ready hosted build.
- A fresh exact-pack Veyra/Rootguard capture was attempted for 25 seconds. This executor exposes only Godot's headless display; frame readback never completed and no image was produced. No older screenshot is reused.
- Windows export remains blocked by missing Godot 4.8 Windows templates. Native Windows execution, a documented two-home reconnect on 3038, sustainable hosting after the existing deadline, Steam verification and scale beyond the established eight seats remain unverified.
