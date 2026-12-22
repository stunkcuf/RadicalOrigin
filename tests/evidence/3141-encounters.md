# Encounter movement and combat · 0.31.41

| Shore | Forest |
|---|---|
| ![Shore](3141-shore.webp) | ![Forest](3141-forest.webp) |
| **Mitpal** | **Brassbound Scout** |
| ![Mitpal](3141-mitpal.webp) | ![Scout](3141-scout.webp) |
| **Pilgrim’s Breaker** | **Warden** |
| ![Breaker](3141-pilgrim.webp) | ![Warden](3141-warden.webp) |
| **Tideglass** | **Vault Custodian** |
| ![Tideglass](3141-tideglass.webp) | ![Custodian](3141-vault.webp) |

These captures use the packaged client in one field with controlled poses and camera positions. In the shared realm, look for the Brassbound Scout patrol near X −435, Z −965 and Pilgrim’s Breaker near X 173, Z −1100. The Vault Custodian belongs in Echo Vault. Their spawn logic, damage, reward and attack footprints are unchanged.

## What was checked

- Game code selects the approved body for each encounter. Tested independent copies, 96 movement samples per model, wind-up, interrupted wind-up, impact recovery, and the distant Vault rig. Shore and Forest use their approved R3 meshes with gameplay-driven joint movement. The three stone fighters share a movement controller and retain their own models.
- The test passed 1,033 checks headless and 1,042 with rendering. The combat simulation exercised 15 species and attack combinations, including damage, snapshot decoding on the current and legacy readers, and rejection of invalid attack indexes and recovery times. Recovery uses unused values in an inactive cast row, preserving packet width.
- The initial campaign test still checked the retired four-part vault body. The 211,236-byte client overlay updates this test to inspect the near and distant animations. The complete campaign then passed 19 groups, including Echo Vault, dodge, rewards, the seven restoration plazas and Waystone travel. The matching server pack passed 13 groups. Four alternating 3140/3141 save runs preserved v17 profiles and the single award. A local native authority accepted a verified TLS 1.3 connection.
- Mounted the exact launcher pack against the cached private files. Checked the 201 server and 202 encounter chunks by digest. Reopening a 3140 installation fetches a 144,970,692-byte content update plus the small launcher pack.

## Test limits

The campaign and rendering runs used Godot 4.8 on Linux with the Windows content. Early runs exhausted available memory on the shared build machine. Consolidating identical build inputs let both complete. The software renderer still logs two 349,524-byte texture warnings at shutdown. A Windows graphics benchmark and a live multiplayer fight remain unmeasured.
