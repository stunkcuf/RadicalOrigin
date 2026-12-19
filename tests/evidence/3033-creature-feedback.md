# 0.30.33 creature combat feedback evidence

Verified December 19, 2026 Pacific. Candidate only; not deployed.

## Player-visible change

- Six common creature families share one presentation layer for damage recoil, cast-warning pulse, impact and defeat bursts.
- Eighteen original runtime-synthesized spatial cues cover hit, warning and defeat with family-specific pitch/timbre.
- Shared-realm presentation reacts to replicated health and cast state. Campaign presentation reacts after its authority applies the result. This module never selects a target, computes damage, awards loot or writes a save.
- Headless/dedicated runs skip listenerless audio nodes.

## Exact artifacts

- Windows game pack: 7,258,696 bytes, SHA-256 `a1784c2482492f2d907eb15a112ec9229d9459646ba49d156814a93ee413cbe9`.
- Native Linux authority: SHA-256 `a17ebb5cf788c6325b82074beff7f88734591df67745e92ab51e7cd6c7ee67ec`.
- Native embedded tail: 7,258,704 bytes, SHA-256 `cd6d35224e85abe76a4143b276afcffef760c17681e9c11f3662a1a92db09b83`, 11 immutable parts at 720,000 bytes maximum.
- Windows archive: 44,527,530 bytes, SHA-256 `f7ed6215a974696e26dc4ad5a8076642ddf4ab1bdb930e49c92f9bd01f5166b6`.

## Verification

- Exact-pack `creature_feedback_qa.gd`: 18 distinct PCM signals, hit recoil, warning pose and defeat burst.
- Exact-pack full `--self-test`: all campaign, shared-world, capacity, persistence, combat, crafting and save suites passed.
- Exact-pack `equipment_capture.gd`: fresh hero creation, gathering, combat, personal loot, material filtering, quest, crafting, reward, visible Bulwark equip/stow/re-equip, exit and resume with the same identity, stock and gear.
- Natural shared-world graphical capture: Vael targeted a Howler; authority health changed 254 → 194 while damage text, recoil and impact ring rendered. Software OpenGL on Linux using the exported Windows game data; this is not native Windows execution. Dummy audio was not audibly evaluated. Two 349,524-byte renderer textures were reported leaked at process shutdown.
- Exact native TLS rollback: candidate → unchanged 3019 → candidate retained the same v11 identity, resin, Aether and active commission.

## Remaining release gates

- No live promotion, external-network test or new host readiness check occurred.
- Native Windows launch, patch, two-home reconnect and audible device QA remain required.
- This is a private authoritative playtest candidate, not evidence of MMO scale or Steam readiness.
