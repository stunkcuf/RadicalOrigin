"""Build the cumulative post-3142 trusted gameplay overlay."""
from pathlib import Path
import subprocess, sys

root = Path(sys.argv[1]).resolve()
target = Path(sys.argv[2]).resolve()
release = int(sys.argv[3])
files = [
    "combat_input.gd",
    "realm_combat_kit.gd",
    "party_panel.gd",
    "party_quest_plan.gd",
    "realm_charms.gd",
    "realm_inventory.gd",
    "realm_journey.gd",
    "realm_store.gd",
    "realm_story.gd",
    "realm_story_pact.gd",
    "realm_wayfinder.gd",
    "realm_world.gd",
    "release_info.gd",
    "trial_hud.gd",
    "trial_runtime.gd",
    "trial_sim.gd",
    "adventure_log.gd",
    "expedition_tactics.gd",
    "realm_frontier_sim.gd",
    "realm_reservoir_sim.gd",
]
if release >= 3223:
    files += ["realm_survey.gd"]
if release >= 3211:
    files += ["realm_loadout_sets.gd"]
if release >= 3210:
    files += ["adventure_salvage.gd", "realm_regional_events.gd"]
if release >= 3207:
    files += ["realm_armor_techniques.gd"]
if release >= 3205:
    files += ["realm_regional_quests.gd"]
if release >= 3191:
    files += ["realm_combat_report.gd"]
if release >= 3189:
    files += ["realm_recall.gd"]
if release >= 3187:
    files += ["realm_gear.gd"]
if release >= 3186:
    files += ["camp_journeys.gd"]
if release >= 3182:
    files += ["craft_orders.gd"]
if release >= 3181:
    files += ["realm_revive.gd"]
if release >= 3180:
    files += ["realm_loot.gd"]
if release >= 3179:
    files += ["realm_field_contracts.gd", "realm_progression.gd"]
if release >= 3175:
    files += ["settlement_commissions.gd"]
if release >= 3151:
    files += ["party_expedition_panel.gd", "realm_party_expedition.gd"]
if release >= 3152:
    files += ["wilderness_paths.gd"]
if release >= 3161:
    files += ["realm_workshop.gd"]
if release >= 3171:
    files += ["realm_weapon.gd"]
if release >= 3168:
    files += ["realm_armguard.gd"]
if release >= 3166:
    files += ["realm_earned_gear.gd"]
if release >= 3165:
    files += ["realm_avatar.gd", "gear_combat_pose.gd", "approved_gear_presenter.gd"]
if release >= 3163:
    files += ["expedition_trials.gd"]
if release >= 3162:
    files += ["realm_build_workshop.gd"]
if release >= 3159:
    files += ["realm_supplies.gd", "realm_trade.gd", "trade_panel.gd"]
if release >= 3256:
    files += ["game.gd", "mouse_combat_preferences.gd"]
assert all((root / name).is_file() for name in files)
presets = root / "export_presets.cfg"
original = presets.read_text()
a, b = original.split('name="Windows Desktop"', 1)
b = b.replace(
    'export_filter="all_resources"',
    'export_filter="resources"\nexport_files=PackedStringArray('
    + ", ".join('"res://' + name + '"' for name in sorted(files))
    + ")",
    1,
)
try:
    presets.write_text(a + 'name="Windows Desktop"' + b)
    subprocess.run(
        ["godot", "--headless", "--path", str(root), "--export-pack", "Windows Desktop", str(target)],
        check=True,
    )
finally:
    presets.write_text(original)
