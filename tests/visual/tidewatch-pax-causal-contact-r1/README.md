# PAX causal contact R1 — wire-state and recovery diagnostic (test only)
**WIP/HOLD. No gameplay code mount, release, private save mutation or new art.** All source and solver dependencies are the exact pins in the associated evidence. The fixture uses a native 56-bone skeleton with the retained original PAX R2 animation library, but it does not run the current full scene or equipped avatar.

## Reproduce

- Use the original 3128 source archive and 128 exact source-chain patches from [the 3256 source chain](../../release3256/source-chain.json). Restore the cumulative source using the previous exact [partial recovery procedure](../tidewatch-pax-forward-r2/restore-source-subset.py) and [coastal rib/native fixture](../tidewatch-coastal-rib-placement/) (48/307 combined pins restored). The native dependency closure includes original simulation scripts, shaders and retained GLBs, not replacement art. Use exact source files, not public stale 3087 source.
- Copy exact reconstructed `trial_sim.gd`, its dependency closure, `trial_protocol.gd`, `realm_hub_pages.gd`, `realm_survey.gd`, `realm_store.gd`, `reach_art.gd` and its height/art preload closure into a new isolated Godot project. Store exact cumulative `trial_runtime.gd` as `runtime-source.txt` (test inspects interpolation expressions without loading live runtime). Verify `wire-source-chain.json` via `verify_wire_source.py <3128-archive> <source-chain.json> <patch-dir> <fixture> <fresh-destination> <report.json>`; it reads only five selected code members and checks SHA256 + Git blob identity of all 128 patches.
- Use the exact original PAX rig and exact `PAX-Forward-Motion-R2.tres` from Art's R2 handoff, and exact `pax_causal_contact_r1.gd` from [Art R1 handoff](https://github.com/stunkcuf/RadicalOrigin/issues/14#issuecomment-8120059594). Copy the two test scripts here into fixture root. Do not install these files in the game. Art's own exact independent fixture also requires `authority-traces.json` and its QA script; see Art's handoff.
- Use Godot 4.8 stable and a minimal `project.godot` with gl_compatibility. Import native fixture assets using `godot --headless --path <fixture> --editor --import`. Use a fresh isolated XDG data/config/cache directory. Run:
```sh
godot --headless --path <fixture> --script res://pax_wire_stop_qa.gd -- --isolated-local-qa <absolute-output-json>
```
- Require **no SCRIPT ERROR or ERROR** in output, exit code 0, 10,557/10,557 assertions, 104 cases, 44 recorded guards/diagnostics. Repeated JSON must match `wire-qa.json` byte-for-byte, SHA256 `c957cf047988c50a74a898310939a44deb3162c387b618c5624b040a1b903d09`. The raw Art reproduction independently returns 28,636/28,636 with exact report/exemplar key/trace hashes.

## Scope and intentionally rejected work

The gate is a test-only current observation policy (not a real player input path): it waits for two distinct accepted identical root targets after compatible straight forward travel. A stopped target is NOT proof of released input; real local input must suppress the gate while held, and a forward static-walk clearance check blocks the reproduced wall case. No extrapolation, no new wire fields, no inferred remote input, no authority writes. A real round-trip, animation-controller ownership/phase, actual input, gear/LOD, turning, slope/river motion and GPU/Windows scene QA remain open.

The generic 0.14s resume blend reaches the target local pose and still fails contact quality: 221.25mm drift and 5.94m/s nominal planted-foot speed. Retain this as a rejected diagnostic, **not** an accepted recovery solution. The actual dodge fixture cancels correctly; its production equipped dodge pose is not evaluated. Continue Art's phase-aware replant/recovery work before mounting anything.

`wire-qa.json` records exact native conditional observations, not platform, GPU, multiplayer WAN or real gameplay test evidence. `guard` records include the rejected generic seam and missing raw solver nonfinite guard; the fixture passes when those limitations are reproduced and isolated, not when they are deemed safe for release.
