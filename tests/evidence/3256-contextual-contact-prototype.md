# Contextual first-hour NPC, gathering and quest contacts — isolated source WIP (Dec 26, 2026 Pacific)

**Not live. Not part of immutable staged 3256.** Latest release remains live 3255. Source-only candidate after verified 3256 + regional rewards + optional ground click walk. Also tested with the actual combined Terrain R2+Cover R2/pockets+Entrance R2+Cover R3+Street R2 source. No new authority action, protocol, save field, region, or reward. No player data touched.

## Player-facing change

A single nearby contextual prompt becomes an obvious click target when the exact current first-hour instruction is usable. It is the existing HUD prompt lane, not a new modal, pop-up, or quest auto-accept:
- At Ilyra's Waystation commission: click **Accept commission**, gather three Lumenstone from the actual nearby ore, click **Forge conduit seal** at Renn, then **Deliver seal** at Ilyra. Existing E stays as an alternative.
- At the actual Tidewatch guide, click **Speak to** / evidence contact; later choose a chapter reward, then select and explicitly claim a gift using the preceding reward card WIP. Ordinary local guide account opens its own chapter without changing tracked route; click Close on the full-height story card, or use L/Esc. Compact legacy cards retain keyboard close. Existing region/finale choices and control shortcuts are not removed.
- Ground clicks still only walk if opted in. Click the displayed context, not an actor body. Ambiguous/compound prompts retain their old keyboard controls. No automatic walk, NPC interaction, targeting, reacceptance, gathering, or reward.

Preview and dispatch share the exact existing authoritative E path (plain action 5) or open the existing journal. Mouse hit requires the actual painted rect; current site/hero/build/book/commission state/operation and displayed prompt must still match. Suppress same-state repeated sends for 1.3s, allow explicit retry, consume stale and double/modified clicks without targeting or advancing ground movement. Modal ownership, camera dragging, intro, disconnected/stale snapshot, downed, travel lock, storage failure, explicit nearby rescue and competing forge/loot services guarded. No special client write. Small viewport fallback avoids hidden hit targets.

## Evidence and reproducibility

[Exact patch](../ux/3256-contextual-contact.patch) SHA256 `03d4814ebcd501338ea16e04a34f4047b022baa700ec737e8fac95f30cfa3e14`, [fixture](../ux/contextual_contact_qa.gd) SHA256 `d3b998e4e601bc477568428d1957b4f55168a111268aa6ef6185324d5f3b3ae2`. Patch checked/applied in order on separate exact 3256 reward + ground-click WIP and again on combined art/UX source with byte-identical runtime/HUD readback. `git apply --check` before applying; copy fixture to game/tests; run in unique `XDG_DATA_HOME` matching `contact-qa-*`: `godot --headless --path game --script tests/contextual_contact_qa.gd -- --isolated-local-qa`.

| Actual combined source QA | Result |
|---|---:|
| [Context contact](../ux/contact-contextual_contact_qa.log) | 145/145, 120 authority ticks |
| [Ground click walking](../ux/contact-ground_click_walk_qa.log) | 101/101 |
| [Ground-click settings layout](../ux/contact-ground_click_layout_qa.log) | 36/36 |
| [Regional reward mouse](../ux/contact-regional_reward_mouse_qa.log) | 120/120 |
| [Mouse combat](../ux/contact-mouse_combat_qa.log) | 52/52 |
| [Directional dodge](../ux/contact-directional_dodge_qa.log) | 539/539 |
| [Combat buffer](../ux/contact-combat_buffer_regression_qa.log) | 33/33 |
| [Mouse settings layout](../ux/contact-mouse_settings_layout_qa.log) | 42/42 |
| [First journey](../ux/contact-first_journey_qa.log) | 47/47, 9,019 authority ticks |

Actual isolated v17 ledger with two authority heroes: clicked exact commission accept, 3 harvests, seal craft/delivery, Tidewatch guide accept, witness, read and close, deliberate reward selection and claim. Each action routes through actual runtime input and authority queue; no ledger change before step, no extra or passive partner credit. Cold reopen verifies both profiles and earned commission/story/reward state. Old E, L and Esc still work. The contact-specific fixture seeds remaining guardian/evidence bits only to test reward; separate fresh journey exercises actual combat/crafting/exploration/exit/recovery, not an assertion of a human 15–30 minute playtest. Headless reproduces drawn rectangle tokens and actual input dispatch, not rendered UX; actual Godot visual layout/hover/flow and movement feel still required. No screenshot, exact Windows export/native/bridge or live promotion performed for these WIP bytes. 
   
Next: rendered in-adventure control access, additional mouse-friendly NPC interactions beyond the opening/guide prompts, optional UI guidance and better character motion/feedback; combine with actual Tidewatch environmental storytelling and graphical QA. Preserve existing live saves and realm; no schedule change.
