# Awakening output and approved-asset regressions — client 3137

December 22 Pacific. Independent check after publishing matching channel and bridge for client 3137; realm authority remains 3136. Exact published bridge SHA256 `43d6ce1647cd6e4cf5a86672c02a6c11968ccf8024e8aa312074cd2861f546e1` read back byte-identical. Existing 3136 content, 3137 authenticated roster pack and bridge's presentation layer matched the [release pins](../../updates/candidates/3137.json).

## Output verification

The existing launcher code was exercised with a controlled local fixture for the channel response and a verified cached content pack. Real graphical Linux Godot 4.8 / Mesa compatibility rendering, with separate local PulseAudio virtual output sinks. The default sink and selected QA headphone sink were recorded independently from their system-output monitors, not from a Godot effect/bus capture. Neither is a physical speaker nor a Windows device.

| Check | First-view fresh Actorian Rogue | Replay from title |
|---|---|---|
| Mounted title | Eldryth 0.31.37 · Build 3137 | Eldryth 0.31.37 · Build 3137 |
| Settings and selected output | PulseAudio, selectable 3 outputs, QAHeadphones selected; Test narration completes | Same |
| Caption and controls | Visible captions; no visible Pause, CC or Mute; Space does not pause; Esc cannot skip first admission | Same controls; Esc returns to title, restart and full playback |
| Native film completion | 67.407 s; subsequently admitted to Waystation at (-4.5, 0, 13), race 4/style 2 | 67.008 s; returns to title with no character admission |
| Selected sink signal (16-bit) | peak 20,688 | peak 20,706 |
| Other sink signal | peak 0 | peak 0 |
| Reference PCM correlation at 12, 24, 38, 54, 62 seconds | .99476, .99548, .99773, .99984, .99966 | .99330, .99913, .99342, .99848, .99991 |
| In-game Master | unmuted, 0 dB; PCM player -3 dB; one sync correction | unmuted, 0 dB; PCM player -3 dB; no sync corrections on completed replay |

The reference comparison uses downsampled mono reference sections with independent output-monitor PCM. The 2-second reference match was excluded because the separate Settings test plays overlapping audio. No narration recording, credentials or user profile was published. First view used an isolated local test save (no production realm).

**Still open: physical Windows audio.** Owner reported silent Windows video after 3133 and has not yet tested the newer audio client. Open the normal launcher, confirm title 3137, Settings → select actual device → Test narration, then Replay opening cinematic. If still silent, use F8 while the film runs to save a local diagnostic screenshot and audio readings. This checks device, driver, bus, mute, stream progress and time sync but cannot prove speaker output on another computer.

## Prior encounter regressions

The exact 3136 base + authenticated 3137 roster layer + final presentation layer also passed Dusk motion 2,942/2,942 and Relay motion integration 107/107, with the original legacy protocol fixture resolved in an isolated test harness.

The [roster checks](3137-roster.md) and [Stonewake checks](3136-stonewake.md) remain separate. Actual Windows GPU/crowd performance, two-home Windows reconnect, Steam release and scale are not claimed. Fresh screenshots of title, first/replay playback, settings, Actorian Waystation and fitted armor, and Stonewake square were captured and saved to the owner's Library.
