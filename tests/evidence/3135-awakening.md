# Awakening output and rendering · 0.31.35

## Windows channel

[Release pins](../../updates/candidates/3135.json) and [incremental source](../../updates/candidates/3135-awakening.patch) apply to the cumulative 3134 source identified as sourceParent. Use Godot 4.8 Windows Desktop export-patch relative to the pinned full 3133 pack, then export-pack the bridge with the patch as client.bin. The delta contains four compiled scripts, awakening_intro, eldryth_title, game and release_info. Both game.pck locations must match the channel. No new media, credentials or artwork in the update. Keep invited 3133 content and earlier routes. No changes to network, saves, v17 authority or Worker. Recover client issues by publishing a higher verified build.

1. Reopen the installed launcher. Check Build 3135 on the title. In Settings select the actual output and press Test narration. The sample uses the film's PCM and level independently of the effects slider. A missing saved output falls back to Default. Dummy disables the test.
2. Use Replay opening cinematic. Press F8 during speech to save a local image. Escape closes Replay. The first view keeps mandatory captions, no playback controls and no skip. Retry and timed media recovery remain.
3. Local files under %APPDATA%\Godot\app_userdata\Radical Origins\ include awakening-replay.jsonl and awakening-replay.png, or awakening-first equivalents. Only the local diagnostics contain the endpoint name. Inspect driver, output, availability, Master gain and mute, PCM, playback, paused state, latency, clocks, correction count and FPS. No automatic upload. A non-Dummy driver and engine peak do not prove a working Windows session or endpoint. Check the Windows per-app output, volume and mute if silent.

## Mounted verification

Copied launcher/boot.gd unchanged beside [qa.gd](../launcher3135/qa.gd). Used disposable XDG_DATA_HOME folders, synthetic owner/feed responses and invite, exact cached authenticated base under user://eldryth-content, actual bridge and channel as absolute paths after -- followed by first or replay. For the cold replay copy only speaker.cfg and append restored. Linux, Godot 4.8, 1280×720 X11 Mesa llvmpipe, cap 30 FPS. No owner account or network sign-in. First view and cold Replay were rendered, with an additional headless Replay using the PulseAudio driver.

* Checked title build, output selection, test line, persistent route on relaunch, visible captions, no playback buttons, Space ignored, first Escape blocked, Replay Escape then full Replay, F8 capture and 3D restoration. Antler QA, Actorian Rogue, spawned at (-4.5,0,13). Separate isolated source gate, broad self-test and interrupted character test passed, including returning to the same pending character, natural completion and cold continue without a second viewing.
* Hidden 3D rendering suspended during film. The graphical 3134 first view needed 24 audio corrections. The 3135 first view recorded one in 67.473 s. Cold Replay recorded zero in 67.139 s. This is a performance finding on software rendering, not a diagnosis of a specific Windows computer.
* Two virtual PulseAudio sinks, QASpeakers default and QAHeadphones selected. Recorded each sink monitor externally as stereo signed 16-bit little-endian at 44100 Hz. Run [measure.py](../launcher3135/measure.py) with the private PCM file followed by folders containing selected.raw and default.raw. Compared two-second windows against the original at 11025 Hz. Fitted offsets include time in menus and the test line. Do not interpret them as lip sync. Raw recordings stay private.

| Run | Selected peak | Default peak | Correlations at 2, 12, 24, 38, 54, 62 s |
|---|---:|---:|---|
| First | 20705 | 0 | .999, .445, .997, .996, .990, .998 |
| Replay | 20708 | 0 | 1.000, .744, .994, .998, .760, .999 |
| Cold Replay | 20702 | 0 | .994, .996, 1.000, .990, 1.000, 1.000 |

The early sample can match the Settings line. Some windows matched less closely. The later matches establish routed narration beyond the sample. Still need Windows WASAPI and actual audible output. No native GPU, Steam or external two-home result.

## Visual integration tests only

No shipped hashes or first live build for either swap. See [3134 provenance](3134-awakening.md). Separate isolated Godot project copies with exact reviewed inputs are required.

* actorian:in-game:1 and roster:in-game:3 → gear-fit:in-game:1 → combat-presentation:in-game:1. [Spawn comparison](../visual3135/waystation_fit.gd) used the reviewed combat project. Actorian SHA256 2acfc591df76981f50c3ed4eb5c19fd4cc0227ed822482a3033255f32131fd2c and Veilblade 670df364855c5d3cd04adec7e643edcf0afeb65b764ae705894271ae0a87cf90. Mounted client still uses nine meshes and no Skeleton3D. On local Continue, fitted the same starter Rogue with 74 bones, Idle, Hand.R grip, tier 0 Veilblade and no chest. Front view nearly black. A test-only layer light improved visibility. Median frame intervals over six frames were 338 ms legacy, 354 ms fitted, 331 ms with fill on software rendering. Fix texture UID fallbacks and lighting, integrate action/gear transitions and verify crowd and GPU budget before release.
* architecture-stonewake:in-game:2 at (-1100,0,4550) is separate from the Waystation. [World fit](../visual3135/stone.gd) verified the four R2 GLBs by manifest SHA256 and replaced exactly 11 Town5 anchors on streamed terrain. Includes hearth lanterns at local (±3,43) omitted by the earlier probe. Cross at Z 41, superseding Z 42. Five approaches passed at 0.55 and 0.85 m. Local simulation of current rules walked through 11 of 11 buildings. Proposed envelopes blocked all 22 directions. Before shipping implement shared movement and sight rules, safe escape for old positions and verify 5 cm floor offset against paving.
* Eight avatars, 240 CPU movement and animation steps, median/p95 212/290 microseconds. Rendered near and crowd frames at 166/191 ms median. Tested explicit near → far → near swap with matching materials across 129 surfaces, 178456 → 9970 triangles. Same distant camera median frame interval 149 ms original and 105 ms reduced, 1150 draws each. Near return 162 ms. Ten measured frames per view. Automatic transitions, scene context and Windows GPU cost still open. Both isolated visual scenes logged two 349524-byte GL texture leaks at shutdown, requiring follow-up.
