# Radical Origins — Eldryth campaign (0.9.6)
This playable offline 3D campaign implements the recovered original Radical Origins concept. It is a standalone campaign build, not the final networked MMORPG.

## Play
On Windows 10/11 x64, unzip the Windows distribution and run RadicalOrigins.exe. No Godot editor or internet connection is required for an exported build. This is the Settlement Restoration update. For source development open project.godot in Godot 4.8 and press F6/F5 (F5 runs the main scene).

- WASD/arrow keys: move. Left mouse / 1 / Space: strike. 2 or the Resonance hotbar button: area resonance.
- 3: heal; 4: class signature from level 2; 5: consume a crafted tonic; 6: class technique from level 3; 7: class mastery from level 5; Shift: dodge. E: harvest a resource, recover a fragment, or interact with an NPC or gate.
- I/B: equipment & pack. M: local map and Waystone atlas. K: talents. J: campaign journal. L: field contract. Press the same shortcut or Esc to close; switch directly using another shortcut or the panel tabs. Tab: select a target. Hold right mouse and drag: orbit camera (middle mouse also works); mouse wheel: zoom.
- Create a hero using exactly 27 attribute points; choose from five factions and ten sub-factions. Preset classes and editable attributes affect damage, range, health, movement, recovery and loot.
- Defeat guardians and collect 3 fragments in every region to unlock the next gate. Guides heal and offer gold-funded weapon refinement.
- Your campaign saves automatically at each fragment, victory and region transition. Death preserves completed objectives.
- Choose to restore, destroy, or reforge the light after the final boss.

## Settlement Restoration (0.9.6)
- All seven safe settlements have a named local steward and construction plaza, marked **R** on the map. In Tidewatch, look toward the western lane near the inn and Waystone. Approach the steward and press E, or open the read-only restoration plan from the Cartographer or Artisan. Each region has its own rebuilding narrative, original prop kit and completed landmark.
- Restore the lamps (2 of each material), supply depot (4 of each), then culture-specific landmark (6 of each). Each explicit confirmation consumes exactly that amount of Ironroot Ore, Dawnleaf and Echo Quartz and pays gold and XP. The 21 projects replace rubble with functional lamps, supply crates and seven unique silhouettes: Beacon of Return, Heartwood, Signal Crown, Ember Vigil, Luminara Spire, Oathstone and Dawn Array. Art changes immediately and persists through death, travel, and save/load.
- The existing one-time survey deposits retain their exact IDs and locations. Discover one of each material in a region to unlock renewable **reclamation routes**, even if all gathered materials were spent on crafting. Accept at the steward; three distinct green-marked supply crates appear at already-discovered sites, one per material. Gather with E, retain the materials immediately, and return to the named steward when the tracker and map show the gold ?. The reward is 14+4×region gold and 20+5×region XP; the restored lamps add 8 gold to every completed route. No extra campaign kills, relics or survey XP. Routes can be repeated, with rotating locations as more sites are discovered.
- Restored supply depots reduce workshop gold fees by 2 in that region, without changing material costs. A completed landmark raises reclaimed material yield from 2 to 3 per crate. These rewards make repeat exploration and crafting sustainable rather than resource-limited.
- Restoration is optional and independent of story gates/field contracts/hunts and Echo Vault. Only new restoration records are added, per region. Older saves still load with all previously collected materials, gear, survey history and story progress unchanged. Partial route harvests and completed project/reward counts persist; no individual crate can be harvested twice in one run and a reward requires returning to the steward.
- Automated QA covers all seven construction sites and route reachability, 21 actual project confirmations, material costs and project art, locked/remote/duplicate/insufficient guards, the no-material recovery loop, exact rewards, local workshop discount, enhanced yield, old-save compatibility, partial route travel/reload and dungeon isolation, plus 1280x720 dialog and map checks.

## Echo Vault (0.9.5)
- First original 3D solo dungeon in Tidewatch Refuge. Reach level 2, look for the teal **Echo Vault** arch on the eastern settlement lane (D on M map), or ask the regional guide. Approach the arch and press E to enter.
- Three connected chambers: defeat three vaultbound in the Flooded Approach; defeat the two Relay Gallery sentinels, then activate both brass relays with E; confront the original Tidebound Custodian at the sanctum. Gates physically stop movement and dodge until the required encounter is complete. The distinct suspended diving-bell construct alternates a close crush, frozen lane lance and targeted pulse; attacks accelerate below half health.
- Original basalt walls, bronze partitions, geometric floor inlays, illuminated relay columns, glowing doorway and custom guardian silhouette. Dedicated objective tracker, local map, journal and contract tabs show live stages, hostile positions, relay locations, distance and direction, gold ? cache marker and exit. M opens the dungeon map (no remote Waystone travel).
- Defeat the Custodian and approach the marked cache to claim 80 gold, 120 XP and the Rare +6 Focus Vaultforged Sigil on your first completion (a full pack salvages the sigil for 18 gold). Subsequent completed expeditions grant 35 gold and 70 XP. Return through the southern entry arch; unclaimed dungeon progress resets when you retreat, die/retry or quit. The optional completion count is the only new durable field: original quests, guardian IDs, fragments, equipment and campaign region stay intact. No individual dungeon kills award campaign credit or loot.
- Automated QA uses the live entrance, physical movement/dodge rules, real attack path, relay ordering, boss warning and impact, dodge immunity, phase change, reward UI, duplicate/remote claim guards, first/repeat rewards, death/retry, retreat and reload. Existing source tests remain in place.

## Class Mastery (0.9.4)
- Four combat classes now have two additional abilities, unlocked automatically by existing levels at level 3 (key 6) and level 5 (key 7). The eight-slot clickable hotbar displays level locks, cooldowns, original skill icons, energy availability and hover tooltips. K → Class abilities explains costs and mechanics. Custom stat builds inherit their existing signature class.
- Warrior: Sundering Blow exposes armor for 6s (+25% subsequent damage); Iron Resolve halves incoming damage for 5s and restores 20 resonance on the first actual hit. Mage: Frostbind slows pursuit for 5s (55%, or 25% for the Warden); Conduit Arc chains through at most three distinct targets, with 35% extra damage against chilled foes. Chain range is 9m initially and 6m per hop.
- Rogue: Venom Cut applies four one-second damage ticks; Nightfall is a heavier finisher, 40% stronger against poisoned or below-35%-health targets and grants 0.75s of evasion. Cleric: Judgment marks a target for 6s and restores 18% of actual damage on later hits (up to 12 HP per hit); Dawnfield places a 4.5m field with four one-second pulses that heal the player when inside and damage nearby foes.
- Distinct original spell effects, short-lived meshes, eight procedural action poses, and existing commercially usable character animations. Target frame shows relevant debuff durations; the player frame shows defensive/field durations. Standard skill input keeps the selected target, respects reach, energy, level and cooldown. Offensive abilities cannot be cast from the safe zone; timed enemy effects clear when retreating or leashed, while fields cannot harm foes from safety.
- All new damage routes through the existing single enemy-defeat ledger (campaign, contracts and hunts). No saved fields are added: skills derive from existing class/level, and combat timers reset on death or travel. Old saves are compatible. QA tests actual input, the eight skills and their conditional effects, UI and animation poses, exact poison-kill persistence, boss slow resistance, safe-zone behavior, and the complete campaign.

## Wilderness Hunts (0.9.3)
- Once a region's main campaign gate has been cleared, return to its Cartographer to take a renewable wilderness hunt. Newly accepted hunts spawn three local roaming enemies in accessible, deterministic sites away from story objectives and resource deposits. Orange rings/map dots distinguish hunt targets from other hostiles; the Cartographer's H marker becomes a gold ? when the hunt is ready for turn-in. Sanctum hunts use Order sentinels rather than resurrecting the unique final boss.
- Unengaged hunt enemies wander small loops, then use the existing attack telegraphs and safe-zone leashes in combat. The hunt tracker shows progress, distance/direction to the closest foe or turn-in, and the map shortcut; the journal also links to the hunt panel.
- At the Cartographer, claim a regional gold/XP reward and two of each crafting material. Accept again to start another hunt. Renewables make revisit travel, gear crafting and post-campaign progression useful without respawning unique story guardians.
- The optional per-region hunt ledger records accepted level, defeated hunt IDs, ready status (derived from all three kills), and completed runs. Defeated hunt targets stay defeated across death, save/load and Waystone travel until the reward is claimed and a new hunt is explicitly accepted. No per-kill XP, gear or gold, no campaign kill credit or field-contract credit. Older saves without hunt fields automatically have no hunts accepted.
- QA exercises all seven zones' site reachability, safe wandering, actual combat hit path, exact save/reload, partial travel, remote and duplicate reward guards, repeat acceptance, and UI/hotkey/map layout. The original campaign, crafting, combat and field-contract tests remain in place.

## Field navigation and quest clarity (0.9.2)
- Inventory, map, talents, journal and field contract now use separate shortcuts and visible tabs. Menus can be switched directly, including while another is open. Title, creation and death screens retain their own input handling.
- The local schematic map shows player position, settlement, roads, live fragments, hostiles, Waystone and contract targets. Completed contracts show a gold question mark over the named giver, on the minimap and on the map. A persistent objective-complete tracker gives the exact turn-in NPC, distance/direction and map shortcut; a completion toast announces when the objective is ready. The contract panel changes from field instructions to reward collection.
- The rescued reincarnate keeps pace with the player, waits when separated, steers around nearby obstacles and has a visible refuge destination. An active escort can be regrouped from its contract panel if separated or stuck. On reaching safety the survivor immediately stops running and remains idle. Rewards still require reaching the actual giver, and cannot be claimed twice.
- No new save fields, rewards or third-party assets. Previous accepted and completed-but-unclaimed contracts use the new state-specific UI. QA uses real routed input for each menu, map projection checks, all seven contract layouts and turn-in markers, realistic escort traversal, wait/regroup, idle/reload and one-time claim, plus the existing campaign and combat suite.

## Player feedback hotfix (0.9.1)
- Hold right mouse and drag for free horizontal/vertical camera orbit, with cursor capture until release. Middle mouse remains an alternative. The camera releases on opening menus or losing focus. WASD remains camera-relative. Resonance moves to key 2 or the clickable hotbar, so orbiting does not attack.
- Rebuilt the campaign journal as a readable single-column quest log: current region, actual campaign objectives, attributes, relics, active contract information, details and atlas navigation. Removed the redundant grid that collapsed region names into single-letter columns. Escape closes the journal and contract screens; accepting a quest returns directly to play with its tracked objective.
- The four class signatures now have distinct poses and effects: Earthshatter raises rocky spikes and amber shockwaves; Astral Surge bursts violet crystals over the enemy; Shadowstep leaves a violet movement trail and slash; Sanctuary raises a gold-green ward. Basic melee alternates slice/chop; casters fire bolts; resonance expands cyan pulses; recovery, tonic, dodge, gathering, and interaction have separate animations. Existing CC0 humanoid animations and original procedural faction poses are reused; all new VFX are original. Damage, cooldowns, reward and save schemas are unchanged.
- QA recreates the reported quest state, checks all seven journal/contract layouts and button bounds at 1280x720, simulates camera input and menu/focus release, verifies no RMB attack, tests key/hotbar resonance, action clips, distinct poses, all four signatures and the existing full campaign. QA modes use dedicated saves. Native Windows interactive and graphical review remain separate.

## Waystones of Eldryth update
- Eldryth is now connected: violet Waystones in all seven safe settlements allow free return travel between unlocked regions. Approach one and press E, or open the atlas with M anywhere to review destinations. Actual travel requires being near the device; the next unvisited region still requires completing the current campaign gate.
- Track campaign completion, fragments, guardians, side contracts and claimed surveys across the atlas. Travel arrives at the destination Waystone. You can finish earlier field contracts and explore uncollected caches and resources without losing later progress, including after the final story choice.
- Per-region progress records exact defeated guardian IDs, collected fragments and opened chests. Repeated gate crossings cannot duplicate relics, gold or XP. Gathered materials, equipment, talents, surveys, optional contract milestones and the ending remain global/durable. Live enemy health, unfinished escorts and defense waves reset when the region is unloaded. Defeated campaign guardians and collected resources do not respawn.
- Older campaigns retain original character, inventory, rewards, current region and objectives. On Continue, the exact original save is backed up as a `radical_origin_campaign.json.pre-waystones-*.bak` file before migration. Historical regions were necessarily cleared to advance; mark them complete and suppress both historical chest spawns because older builds did not record whether they were opened. Current-region chest history and known gathered sites retain their original IDs. Old partial kill counts migrate using the prior first-N spawn suppression; new kills use exact identities.
- QA validates actual atlas travel buttons, sealed and remote travel guards, all seven safe arrivals, older save migration and byte-identical backup, independent fragment/guardian/chest ledgers, resource and field contract continuation, repeat rewards, round-trip save/load, and return travel after the ending. Separate layout QA checks all seven atlas rows inside a 1280x720 viewport. Test modes use dedicated QA save filenames, not the real campaign.

## Field Contracts update
- Seven optional, region-specific activities with named local quest givers and original field props. Look for blue markers, accept at the quest giver, complete the activity, and return for the reward. The journal shows the active contract and its clues.
- Tidewatch: walk beside a rescued reincarnate until they reach the safe gate. They wait if you move too far away; no separate escort health bar.
- Mystic Forest: awaken three living rootstones. Northern Relays: align three terminals in the correct order using the engineer's clue. Dusk Wastes: hear three different preserved memories. Island of Light: carry two provision bundles to supply stations without spending crafting resources.
- Astral Vale and Sanctum Prime: defend a resonator or capacitor against two waves of original enemies. Stay inside the light-blue ring; retreating or reawakening resets the encounter, while the accepted contract persists. Contract foes do not contribute campaign kills, loot or XP; rewards are paid once on return.
- Accepted, completed and claimed states persist, and older saves default to available contracts. Main campaign gates and rewards remain unchanged. Since v0.9 you can return to unfinished contracts through Waystones. Saved gathered-site IDs are unchanged; v0.8 field props may have shifted uncollected positions from earlier builds.
- Headless QA validates the full quest flow, all new sites reachable by the existing movement collision rules, escort movement and reload, ordered terminal rejection, individual discoveries and deliveries, live-defense wave cleanup/reset, separate combat kill accounting, one-time rewards, save/load, revisits and all existing campaign tests.

## Guardians of Eldryth update
- Seven original enemy families replace generic humanoid/skeleton campaign opponents: sea-worn floating Shorebound Shades, corrupted root sentries, quadruped relay constructs, four-legged dusk revenants, astral shard spirits, stone-armored Order Gatekeepers and the levitating Eternal Warden.
- Each region has its own attack roster and animation poses; 15 attack patterns include melee sweeps, targeted bursts, beam lanes, charges and heavy slams. A red warning fills during the cast, remains locked to its original geometry, and exactly defines the hit area. The selected-target UI displays the attack and cast progress.
- Step out of the warning, dodge using Shift plus movement direction, or interrupt via Resonance (2) and damaging signatures (4). Enemies locally steer around obstacles, telegraph their attacks, and disengage when the player enters the safe settlement or they exceed their leash. The original player rigs now use class-specific casts and melee swing arcs; Tab targets nearby enemies only.
- The Eternal Warden alternates three attacks, becoming faster and stronger below 50% health. Health totals, campaign enemy counts, lore, objective IDs and save schema remain unchanged.
- Headless QA verifies the seven models, all attack geometry boundaries, real hits and misses, invulnerability, interrupts, safe zone, boss phase, movement steering, approach, the actual dodge action and warning removal on death. These are original stylized procedural rigs, not motion-captured skeletal animations; network multiplayer is not yet implemented.

## Five Peoples update
- All seven settlements have individual names, culturally themed architecture, paving, fortifications, banners, atmosphere, wilderness scenery, mountain/citadel silhouettes and a unique community landmark (signal tower, grove, relay array, remembrance monument, astral crystal, rune-stones and ring-spire).
- Four original non-human playable character rigs: U-X13 reactor-armored cyborgs, horned Mitpal Bugganes, floating Swathern Ethereals, and antlered Actorian Wendigo. Local service residents and story guides reflect their region's people. PAX retains its existing CC0 animated human models.
- Distinct class weapons and sub-faction accent colors for the original rigs. Existing character and campaign save fields are unchanged. Already gathered resource IDs persist; positions of uncollected deposits can change with the new scenery.
- Original GDScript mesh art is in region_art.gd and faction_art.gd. Structures are exterior scenery, not enterable buildings. The appearance remains stylized, with simple procedural character locomotion rather than fully authored skeletal animation.

## Gather & Forge update
- Nine persistent, hand-identifiable resource sites in each of seven regions (63 total): Ironroot Ore, Dawnleaf, and Echo Quartz. Gather with E near a node; deposits yield two material units. Colored dots on the minimap identify live resources. Gathered deposits do not respawn in this campaign yet.
- Each settlement has a stationary artisan with an original procedural workbench. Craft the region's weapon, armor, focus or a pair of healing tonics with gathered materials and a gold fee. Crafted equipment goes in the existing inventory and may be equipped or sold normally; a full bag and insufficient materials or gold block transactions without spending items.
- Press 5 or the tonic hotbar button to restore up to 55 health (12-second cooldown). The craft journal and bag show materials, while the hotbar shows tonic count.
- The cartographer offers a separate optional wilderness survey in every region: discover one of each of the three resource types, then claim a one-time gold/XP reward. You keep all gathered resources.
- Old saves are read as before, defaulting to an empty crafting ledger. New resource history, materials, crafted gear, tonics and survey rewards persist through death and region travel. Previous regions are revisitable through Waystones as of v0.9.
- Headless QA tests all region spawns, gathering, real workshop button callback, four recipes, insufficient/full-pack guards, single-claim survey, healing, cooldown, save/load and the campaign.

## Soul Talents update
- Level 2 unlocks the class signature on key 4: Warrior Earthshatter, Mage Astral Surge, Rogue Shadowstep, Cleric Sanctuary. Each has a distinct combat or defensive behavior, energy cost and cooldown.
- K opens Soul Talents. One point per level after the first; spend on five talents, up to three ranks each. Changes affect real damage, mitigation, energy generation, movement, dodge cooldown and recovery.
- XP now carries across levels and awards for guardians, fragments, exploration caches, and first-time regional completion. First-time completion also awards gold.
- Existing saves remain readable; talent points derive from level and unsaved legacy talent keys default to zero. Completion rewards apply once; previously cleared regions can be revisited without duplicating rewards.
- Abilities and progression are tested headlessly, including all four signature abilities and the full campaign. Multiplayer remains unimplemented.

## Living Settlements update
- Spawn beside a marked story guide. The quest tracker prompts you to speak with them before showing combat objectives.
- Player cyan ground ring; gold quest NPC; green service NPC names; red enemy names, nearby health bars and selected target ring. NPC models exclude the player model.
- Fixed innkeeper (restores health/energy), quartermaster (equipment), cartographer (journal), and patrolling gate guard.
- Settlements have a paved plaza, lanterns and a fortified gate. Beyond the gate are hunting grounds; monsters leash back and attacks are blocked inside the safe settlement.
- This update preserves existing campaign saves and all seven regions. These are still stylized low-poly areas, not final MMO zones.

## World & Combat update
- Third-person orbit and zoom, compact unit frames, actual minimap markers, target health and clickable hotbar.
- Enlarged regions (~102 x 120 scene units), settlement hubs, animated wandering NPCs and exploration caches.
- Rigged animated characters and distinct enemy models from licensed KayKit CC0 packages; custom cybernetic armors, structures and original procedural terrain.
- Melee and aimed area attacks, warning circles, dodge, interrupts, distinct class skill titles and equipment drops, bag/equipment/selling.
- This remains offline, with no server or live player population. Art and systems are work in progress. Asset notices are in assets/ASSET_CREDITS.md.

## Canon preserved
Reincarnation and amnesia; island-continent of Eldryth; the beam; Shattered Shores; PAX (east), U-X13 (north), Actorian (west), Swathern Lights (south), Mitpal (central); Sanctum Prime; Eternal Order catastrophe; 27-point buy with 8–15 attributes; Warrior, Mage, Rogue, Cleric and freeform builds.

The original browser prototype in the repository root remains unchanged. The offline campaign is new Godot source under game/. The exact dialogue, encounters, region route and combat tuning are new interpretations, not recovered word-for-word from the original notes.

## Build/QA
Install official Godot 4.8 export templates matching the editor version.
    godot --headless --path game -- --self-test
    godot --headless --path game -- --atlas-layout-test
    godot --headless --path game -- --interaction-test
    mkdir -p dist
    godot --headless --path game --export-release "Windows Desktop" dist/RadicalOrigins.exe
    godot --headless --path game --export-release "Linux Desktop" dist/RadicalOrigins.x86_64
The test exercises all five playable rigs, each regional art kit and landmark, clear road and resident stations, the 27-point presets, character creation, every region, normal combat/collection functions, gathering, crafting, gate progression, reading saved data and the final choice. It is not a substitute for Windows interactive QA.

## Steam release status
This is a playable development build, not a completed Steam release. Before commercial release: expand the offline campaign into the requested MMO (authoritative servers, sessions, persistence, multiplayer combat, anti-cheat and operations); improve art, animation, audio, performance, accessibility and test on target operating systems; obtain Steamworks App ID and depots; prepare accurate store artwork and description; upload and test build; submit the store/build checklists for Valve review. Do not market it as multiplayer yet.
