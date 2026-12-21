# Relay Stalker motion R1 — private integration candidate (December 20, 2026)

**Not a live release.** Published build/channel, authority tail, release identity and launcher are unchanged at 3081. The new production EnemyArt branch is opt-in with `--relay-motion-preview`; ordinary clients continue to use the existing lightweight Relay. No production restart, player mutation, access or review decision change. Review catalog v42 had approved `creature-relay:in-game:1` (not the rejected combat telegraph material).

## Changes and provenance

- Exact reviewed GLB extracted from the previously Library-verified `RadicalOrigins-Relay-Motion-Review-R1.zip`, SHA-256 `fb9fb8201f5161844a77dec71a201c3719f441946c7dc43b0fae6d627176548d`; verified against the archive manifest. It preserves 45,876 triangles, 67 surfaces (65 textured), 15 rigid-skinned parts/bones and six editable clips. Godot's extracted texture import outputs accompany the original GLB. No other approval is inferred from this one.
- Integrated at the real game creature creation and animation path, not the isolated design lab. The reviewed +Z forward model is rotated into the established -Z facing convention. All three Relay roster variants retain original approved material/geometry, with attack role conveyed by the existing label and distinct discharge/overload motion. Locomotion samples the authored 0.5s/1.325m stride from visible travel, not snapshot jitter; stop and teleport corrections don't advance it. Idle pose sampling capped at 20Hz. The exact authority windup fraction chooses the authored attack clip; recovery begins after explicit local completion or a near-end motionless remote warning disappearance, ends on recovery duration, and yields immediately to movement. A near-end remote cancellation cannot be distinguished perfectly by the legacy packets; this is presentation only and generates no hit, damage, sound, warning, or reward.
- Existing combat geometry, warning material, simulation, packet schema and persistent v14 storage are unchanged. No new release build number or patch channel; no proposed/rejected art enabled. Kept exact approved materials rather than inventing alternate colors.

## Verification

- Godot 4.8 source and exact Windows-format private export both passed **84/84** focused checks, including bone motion, exact geometry and textures, six clip lengths, beam/shock normal/enraged actual packet round trips, near-end/recovery timing, early cancellation, movement interruption, 1.325m stride on idle-flag interpolation, stop, snap and independent instance ownership. Source creature geometry, locomotion, enemy cast readout and targeted combat regression scripts passed with preview disabled.
- Exported private pack SHA-256 `e34db3d026476d9fcbe8b37b4674c36b8850f431054d0f25b36f90f80af6ff3d` (9,913,284 bytes). Exact pack complete self-test emitted 19 PASS groups and no script errors. The actual unchanged published pack is SHA-256 `d803d2d02704496dffb7a9175aca1fa55e45a21e187f42de6269258c6a6d3783`.
- Real mixed-pack private ENet trial: exact old 3081 host and preview pack client with independent isolated homes. The client created the exact approved Relay from a genuine host snapshot and sampled an actual Relay cast. Both completed ready check, chat/rally exchange, movement/hits, both alignments, all three combat waves, shared victory, invalid intent rejection and orderly disconnect; original campaign fixture bytes unchanged. First test-probe invocation failed on unsupported PackedStringArray.any, corrected the test-only probe and reran successfully with a fresh pair and port. No real identities accessed.
- CPU-only headless test: eight independent instanced rigs / 1,920 pose updates took 22.704ms total (0.095ms per eight-rig sample batch, excluding rendering); eight rigs represent 367,008 source triangles and 536 surfaces before LOD/culling. This measures script sampling, **not** GPU skinning, frame time, shadow passes, draw calls or actual native Windows FPS. Shared mesh/material resources but separate animated skeletons. No new capacity measurement beyond the simulated eight-rig benchmark and two network peers.
- Exact export attempted graphical startup via both X11 and Wayland; neither could initialize a display. No in-game screenshots, native Windows graphics or performance evidence. Both renderer errors explicitly retained in candidate logs. This is why the source is gated.

## Next release gate

Actual graphical capture and representative Windows hardware GPU profiling in dense encounters (especially 67-surface source mesh), camera/readability and movement transition polish, animation cancellation/facing under latency, then normal exact native/TLS recovery and guarded release/launcher checks. If budget is too high, prepare a distinct optimized revision and secure review if appearance changes. Keep rejected telegraphs and pending models gated. Do not mistake the private candidate PCK for the live release.

Reproduce isolated:
```sh
godot --headless --path game --script tests/relay_motion_integration_qa.gd -- --isolated-local-qa --relay-motion-preview
godot --headless --main-pack /isolated/RelayMotionPreview.pck --script /checkout/tests/relay_motion_integration_qa.gd -- --isolated-local-qa --relay-motion-preview
python -B tests/relay_motion_mixed_qa.py updates/windows/game.pck /isolated/RelayMotionPreview.pck --output /isolated/mixed
```
