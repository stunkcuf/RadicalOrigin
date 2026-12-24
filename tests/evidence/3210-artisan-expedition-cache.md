# 3210 — Earned Artisan Expedition Cache
December 24, 2026 Pacific. Cumulative from the verified 3209 Beacon Supply Relay. No asset or Awakening changes.

## Player walkthrough
1. Sign in or resume using the existing launcher. Open J (Adventure Log); Ashglass, Heartwood and Tideglass rows show Artisan cache qualification. Personally win any two **different** expedition types and claim one regional chapter memory. Earlier valid receipts count.
2. Enter Ashglass, Heartwood or Tideglass with a friend or alone. Before the victory, press Z to cycle Classic → Forge → Provisions → Training → Artisan. The fifth choice is earned per hero and available only on a compatible connection. The HUD previews the precise current reward.
3. Fight and contribute normally (including support). On personal victory, Artisan exchanges 2 of that victory's Aether for 1 extra Dawnleaf and 3 extra Sunresin, retaining normal XP and veteran bonuses. Ashglass's base becomes 0 Aether, 3 leaf, 5 resin, 0 tonic, 90 XP; Heartwood 0/3/6/0/90; Tideglass 1/1/6/1/90. Existing inventory caps apply. No new currency or free XP. Use the materials at a known forge or existing earned workshop recipes.
4. Your friend's independently selected loot remains unchanged, and spectators get nothing. Return and resume; earned materials and XP persist in v17. Selection is encounter-local, never a persisted gear or save field.

## Tested
Exact original 3128 archive plus 82 SHA-256/Git-blob pinned code patches restored. Changed source and test matched the independent restore byte-for-byte.

| Test | Source | Exact native PCK | Exact embedded bridge |
|---|---:|---:|---:|
| Artisan cache | 49/49 | 49/49 | 49/49 |
| Signal Circuit (three wings) | 358/358 | 358/358 | 358/358 |
| Ashglass Survey | 74/74 | 74/74 | 74/74 |
| First Journey | 47/47 | 47/47 | 47/47 |
| Economy | 120/120 | 120/120 | 120/120 |

Three heroes navigated to and completed real Ashglass combat and all seven signals; the fourth stayed in hub. Qualified new hero receives Artisan, qualified legacy and unqualified new hero Classic. Confirmed two distinct victories plus claimed memory; rejected unearned/forged/repeated/legacy choices, context-inappropriate fifth choice, mixed-owner partial payment, write failure, spectator and replay. Verified exact allocation in all three expedition types, veteran additivity, capacity and cold v17 reopen. The independent three-wing regression exercises actual cooperative wins; fifth-choice payout in Heartwood and Tideglass was tested via their allocation functions, not a new fourth live encounter. First journey walks the original chapter/forge/settlement route. The headless focused harness reports an ObjectDB instance leak at test exit; no rendered or physical Windows test was performed.

## Exact release integrity
- Source patch SHA-256: b8c25d67183e6d81a6630933463cda7bbde7dfdfeed5cf0da69307c9bf5e1bca (Git blob 4e84574b4acc766273919abceff2ef1edf555750).
- Native PCK: 4,966,856 bytes, SHA-256 efad5f93df09984ded95e0ca1238db13200dead0ee4715730689eaf9ad0b674d.
- Native executable: SHA-256 b1ad5bb5239a250a91ac9c153155da84291709f7150e43a154d2dc54d562b12f. Exact unchanged original Linux boot and 401 of 408 prior resource entries, 7 compiled script replacements.
- Embedded Windows flow: 970,032 bytes SHA-256 41164d9b33b791362a4254f47577e1ee72003bcb1efb518aac5fb7a56fa47284.
- Windows bridge: 978,700 bytes SHA-256 f62926b22f047fcb79dbafcfa388205a3e179d78f698bc4697dbe659d53baebe; retains exact six existing full graphics pins and embeds flow. No new executable/ZIP download instruction.
- Reconstructed compatible 3209 recovery and 3210 forward both start exact native TLS, accept verified loopback WebSocket upgrades, and complete supervised checkpoint on the same isolated post-result v17 fixture without changing ledger bytes. Pack and bridge tests independently demonstrate receipt persistence.
- No display/GPU available; no fresh game screenshot or rendered layout verification. Existing visual resources retained. No claim of physical native Windows two-home play, Steam readiness or measured MMO-scale.

## Live promotion
76/76 immutable 64 KiB R2 chunk readbacks matched. Existing Worker version de44219d-bf43-463c-8aa4-bfccc61bb2f4, deployment 5cda14a4-6110-42f9-8db8-e0b90bc99244. All seven exact modules read back completely, identical runtime exports, compatibility, containers and eight inherited bindings. Fourteen static Git readbacks matched. Before promotion: fresh private ready/empty 3209 and no existing intent, branch/channel still 3209. Target-specific promotion intent verified; existing Worker only, original container/DO/policy preserved. Fresh private runtime ready on 3210 and public health ready; cleared only that exact intent. Launcher channel and branch advanced together to the exact tested bridge.
