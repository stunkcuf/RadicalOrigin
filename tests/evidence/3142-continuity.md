# 3142 source continuity and final ground-warning review · December 22 Pacific

No new client/realm release in this checkpoint. The existing 0.31.42 launcher channel and native build 3142 were verified unchanged: public health ready, fresh private heartbeat ready/unoccupied, existing container running, no promotion marker. The earlier live release pins remain in [3142.json](../../updates/candidates/3142.json).

The owner asked to pause Windows audio work until personal playback testing. No more audio investigation or release blocking on this item until that report. Physical Windows output is not claimed.

## Final warning review
The current concept R2 → model R2 → in-game R1 approval chain is complete. Build 3140 had already shipped the R2 model presentation before this final in-game decision; it is not a newly published asset. To distinguish exact equivalence from merely a similar look, the independently reconstructed 3142 game's `attack_outline.gd` was compared against the final native review's exact `outline.gd`. SHA-256 review a942b955f56cd08d50a39faa71f1d20ef032d79eddceebf076acaf9daa1b27a1, shipped-generator source 7ef810c31b638215b3660039c809b8c49d9473dc964fd9007fdaf024e0dca4f7. Source differs only by comments and loop narrowing for the moving mark. 432 casts, 72,576 assertions and 2,384,640 ordered vertex comparisons across normal/enraged, all 18 attacks, four terrain substrates and three bearings yielded zero mismatches in vertices, surface materials or primitive data. Actual game's independently rebuilt source and mounted pack each passed 1,944 perimeter checks with 154,260 vertices. No new art nor damage/range/timing change. See the actual published [3140 warning captures](3140-field.md).

## Recovered editable source
The previous scratch checkout was removed. Use [recovery script](../../scripts/recover_3142_source.py) and the retained 3128 source archive (RadicalOrigins-Relief-Pact-Preview-3128.zip; SHA-256 884937b85e7c04d8e978f855b7fef1d553550a4db729f3eddb893f2518996baa), the 14 repository patches in updates/candidates, and the design-review source checkout plus the six exact approved source archives retained in the owner's Library:

- RadicalOrigins-EldrythCombatReview-v1-Source.zip
- RadicalOrigins-Broken-Circuit-Terminals-Godot-Review-R1.zip
- RadicalOrigins-Echo-Atlas-Survey-Godot-Review-R1.zip
- RadicalOrigins-Orders-Threshold-Settlement-Godot-Review-R1.zip
- RadicalOrigins-Ashen-Court-Settlement-Godot-Review-R1.zip
- RadicalOrigins-Vault-Custodian-Godot-Motion-Review-R1.zip

The script was executed against a fresh directory and restored all 14 exact Git blob-verified patches, 73 SHA-256-pinned GLBs, 554 exact embedded image buffers and five original LOD MeshLibrary resources. It generates the prior PCM16 stereo WAV. After clean Godot 4.8 import, set its import descriptor compress/mode=0 and reimport, as in the original audio hotfix. Verification performed on independently recovered source and 543,451,704-byte full Windows-format QA pack SHA 96c4f8640f59c577d509a5e78669d1cf265e1d63e99b2039988f6b569fd8e12e (different packaging and hash from published pack/overlays; do not publish as 3142). Local compact source archive extracted/restored all 2,029 asset files with zero hash mismatches. Its Library transfer failed; no durable new archive is claimed. Existing exact source archives/patches and the scripted restoration are the recovery path.

## Tests, reconstructed pack (not native Windows or exact live package)
| Check | Result |
|---|---|
| Actorian and other peoples, four classes, weapons and armor | 2,360/2,360 |
| Local fresh Actorian Rogue, natural first view, Waystation movement, same inventory rig, synthetic gear swaps, accepted hit | 19/19; 74-bone rig, Veilblade, 152 → 119.3856 HP |
| Stonewake 11 placements, grounded hulls, routes and escape, eight CPU actors | 4,113/4,113, 44/44 wall stops |
| Ashen and Threshold routes, 28 placements and LOD | 10,178/10,178 |
| First view and interrupted same-character retry, natural admission, cold resume | Passed |
| [Title Replay QA](../../tests/awakening_replay_recovery_qa.gd) including title build, uncompressed stereo stream, removed controls, always-on captions, Escape and complete replay | 14/14; audio driver Dummy, not device output proof |

Source tests pass the same geometry suites. The attempted graphical display could not open listening sockets, so no fresh game screenshots or Windows GPU measurements in this checkpoint. Existing actual captures: [Waystation](3137-roster.md), [Stonewake](3136-stonewake.md), [towns](3142-courts.md). Prior [system-output monitor evidence](3137-awakening-output.md) was Linux virtual output, not physical Windows.

No save changes, realm restart, extra branch, media disclosure or change to existing launcher. Preserve live v17 authority and build forward.
