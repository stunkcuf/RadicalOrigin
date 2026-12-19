# Eldryth 0.30.39 — creature anatomy, permanent launcher and deletion

December 19, 2026 (Pacific).

## What changed

- Player feedback identified misaligned legs above the Howler's head, and detached Rootguard hips and shoulders. The shared Blender join() exporter had subtracted the anatomical pivot from vertices in the active primitive's arbitrary local coordinates before applying its object transform. Bake the full vertex-to-design-space transform first, then subtract the pivot exactly once; export identity nodes and restore the joint offset in Godot. Regenerated six original GLBs (Astral was byte-identical).
- Dusk Revenant/Howler/Ravager uses an original connected front shoulder and rear hip quadruped with knee, hock and paw chains. Relay and Dusk have opposing diagonal stride pairs; Rootguard and Order Sentry use arms, not legs, for their windup animations. Rootguard/Thornweaver, Relay Stalker, Shore Wraith, Astral Prism, Order Sentry/Runekeeper use corrected GLBs. Heartwood Colossus, Warden, Vault Custodian and Tideglass Custodian use procedural attachment geometry. Shore Wraith has arms and a tail, Astral and Warden hover with shards, and reservoir constructs have deliberately suspended fins. No changes to authority-owned damage, health, reach, rewards or AI.
- Character selection exposes **Delete character** only on an authority advertising it. Exact typed name, authenticated installation pass, one hero plus private fog atomically removed; fresh character creation thereafter. No automatic reset.
- Corrected launcher packaging: the previous distributed archive used an invite-free executable. It patched but did not supply hosted access; this was a packaging issue, not a user mistake. Verified invite-capable permanent root launcher and matching seed restored in the existing Library installation ZIP. Package builder now inspects actual executable/seed via isolated runtime QA before writing any archive. Fixture tests patch and hand off the exact new pack. Missing handoff now reports the actual condition, not "realm offline."

## Immutable artifacts

- Windows pack: 7,272,876 bytes — SHA-256 `68969f912b3449823be0c8355581496d7e92983e5d90c8517fa082b9865321a6`.
- Linux authority tail: 7,272,880 bytes — SHA-256 `b63619ca5089fd1634aa947f46ebc94bc24dc4cad5518b799269fc35e52bc4a2`.
- Linux native executable: 83,100,856 bytes — SHA-256 `010362717f05b397c308d02e3abf9ed3d58be579a77a551621e02d0bc22ec109`.

## Test record

- Isolated Godot geometry test checks actual imported vertex distances to the anatomical pivot and body, identity transforms and stable anchors (not merely a node count). 10 runtime rig IDs, 22 role/coat combinations, idle/stride/windup/strike, quadruped diagonal gait, and humanoid arm-only windup pass. The original Astral shards deliberately hover.
- Exact exported Windows data full headless game QA and exact native tail authority self-test passed under Godot on Linux: character creation, regions, resources, crafting, reward guards, campaigns, story, encounter geometry and reload. Isolated delete/recreate/typed-name confirmation passed; exact launcher fixture loads 3039 with fixed realm origin and access handoff. No native Windows execution. A pre-publication test caught an RPC method-table checksum mismatch against 3019; removed the new RPC and reused the existing needs_hero acknowledgment, with a preview-capability marker that leaves old clients on the legacy card. Final exact 3039 → actual 3019 → 3039 TLS cold recovery passed with the same Aster, resin, Aether, commission and ledger v11 throughout. No new RPC IDs or snapshot fields.
- Release identities match the channel, launcher and Linux artifact; Worker tests reconstructed 51 runtime and 11 authority parts; missing/corrupt artifacts, archive/wake/idle/checkpoint guards and expiry verified in local fixtures.
- Local graphical gallery: fresh disposable Mira Warrior in actual Eldryth; test-only creatures instantiated with production rigs and poses, inspection camera framed front and stride. No live account or environment changed; screenshots are not evidence of external co-op or native Windows graphics.
- Final exact 3039 native reconstruction managed-host TLS drill passed: two distinct identities, silent stall, SIGKILL, new process, automatic rejoin, personal story, hearth, camera, ore and meeting point. Direct bare native diagnostic previously exited 139; supervised authority path is the supported path. Captures use Linux software rendering with dummy sound; graphical exit logged two leaked GL textures. This is a remaining cleanup issue, not a failed capture.

## Hosted context and release gates

Read-only Cloudflare metadata observed the existing 3019 named instance running (1:51 PM Pacific start) and deployment unchanged. The creator reported that BamBam successfully connected, saw improved weapons and encountered Rootguard and Howler. User-reported activity plus host metadata are not a documented two-home native Windows reconnect with retained progression. No live data reads/deletes, access change, forced wake, deployment or additional spend. Host remains 3019, so 3039+ character deletion is hidden there. Existing invited root executable installed exact 3039 in an isolated launcher fixture; live GitHub channel publication is separate from the hosted authority. No replacement launcher is required. Timed playtest expiry remains December 19, 3:22 PM Pacific. Steam verification, sustained hosting and measured MMO scale remain open.

## Follow-up playtest feedback

BamBam reported better maps and weapons, but circles around telegraphed enemies without needing heals. Universal Recovery undermines role identity and potion crafting. Next release target: server-owned pursuit and varied, fair pressure, distinctive class defenses/healer sustain, useful crafted tonics and isolated circular-movement, dodge, crafting, consumption/reload and co-op healing tests. No combat balance changes in this creature patch. BamBam supplied screenshots of a green single-ring Heartwood Insignia (earned decoration) and a yellow double-ring relic matching Stormglass Prism; the paper doll now includes earned insignia/medallion, labels badges, and tells players why stow is disabled away from a forge. Out-of-combat anywhere stow/equip and hiding decorative badges need a matching authority update.
