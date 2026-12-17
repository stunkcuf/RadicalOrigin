# Radical Origins — Eldryth campaign (0.1.0)
This playable offline 3D campaign implements the recovered original Radical Origins concept. It is a standalone campaign build, not the final networked MMORPG.

## Play
On Windows 10/11 x64, unzip the Windows distribution and run RadicalOrigins.exe. No Godot editor or internet connection is required for an exported build. For source development open project.godot in Godot 4.8 and press F6/F5 (F5 runs the main scene).

- WASD/arrow keys: move. Left mouse / 1 / Space: strike. Right mouse / 2: area resonance.
- 3: heal; Shift: dodge. E: recover a nearby fragment, speak to a guide, or use the northern gate.
- I/M: journal & campaign route. Escape: pause and save/return.
- Create a hero using exactly 27 attribute points; choose from five factions and ten sub-factions. Preset classes and editable attributes affect damage, range, health, movement, recovery and loot.
- Defeat guardians and collect 3 fragments in every region to unlock the next gate. Guides heal and offer gold-funded weapon refinement.
- Your campaign saves automatically at each fragment, victory and region transition. Death preserves completed objectives.
- Choose to restore, destroy, or reforge the light after the final boss.

## Canon preserved
Reincarnation and amnesia; island-continent of Eldryth; the beam; Shattered Shores; PAX (east), U-X13 (north), Actorian (west), Swathern Lights (south), Mitpal (central); Sanctum Prime; Eternal Order catastrophe; 27-point buy with 8–15 attributes; Warrior, Mage, Rogue, Cleric and freeform builds.

The original browser prototype in the repository root remains unchanged. The offline campaign is new Godot source under game/. The exact dialogue, encounters, region route and combat tuning are new interpretations, not recovered word-for-word from the original notes.

## Build/QA
Install official Godot 4.8 export templates matching the editor version.
    godot --headless --path game -- --self-test
    mkdir -p dist
    godot --headless --path game --export-release "Windows Desktop" dist/RadicalOrigins.exe
    godot --headless --path game --export-release "Linux Desktop" dist/RadicalOrigins.x86_64
The test exercises the 27-point presets, character creation, every region, normal combat/collection functions, gate progression, reading saved data and the final choice. It is not a substitute for Windows interactive QA.

## Steam release status
This is a playable development build, not a completed Steam release. Before commercial release: expand the offline campaign into the requested MMO (authoritative servers, sessions, persistence, multiplayer combat, anti-cheat and operations); improve art, animation, audio, performance, accessibility and test on target operating systems; obtain Steamworks App ID and depots; prepare accurate store artwork and description; upload and test build; submit the store/build checklists for Valve review. Do not market it as multiplayer yet.
