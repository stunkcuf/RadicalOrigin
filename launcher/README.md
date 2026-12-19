# Eldryth Windows updates

One download per installation. Keep RadicalOrigins.exe with Eldryth.base.pck and the license folder. The base is the exported 0.30.15 Windows pack from updates/windows/game.pck, also supplied in the Windows archive. Its SHA-256 is pinned in boot.gd. The Windows executable embeds only the launcher. Both projects use the same Godot application name and project settings for saves, rendering and controls.

## Invite export

The versioned source has an empty invitation. For an authorized playtest build, use `python3 -B scripts/export_invite.py "$INVITE_FILE" "$LAUNCHER_EXE"` with a private 64-hex group invite outside the repo. Only the digest goes into the gateway. Never commit the invite, the exported EXE, a personal install key or the ZIP. The public pack contains no invite. Existing invited launchers continue to supply the same invite to compatible packs. An invite-free launcher can install the latest game pack but cannot connect; a content-only patch cannot repair that missing credential. The corrected Library archive restores the verified invited launcher and matching original seed; existing successful installations need no replacement.

Use `tests/invite_export_qa.gd` as the Godot script with the packaged launcher as main pack. Pass the absolute base pack path and the group invite SHA-256 after `--` in a fresh patch-test- directory. This checks handoff without contacting the hosted endpoint.

## Packaging a fresh install

From the repository root, use the Windows launcher export and its original seed. The notices directory supplies Godot's license, authors and copyright files. The script collects the other notices from game/assets and checks every archived byte. Choose a new output filename.

```sh
python3 -B scripts/package_windows.py "$LAUNCHER_EXE" "$SEED_PACK" "$GODOT_NOTICES" "$NEW_ZIP"
```

The Launch ZIP puts RadicalOrigins.exe and Eldryth.base.pck directly at the top level alongside licenses. Packaging now runs a local isolated Godot admission-handoff check against the actual exported executable and seed, and refuses an invite-free or incompatible pair before creating an archive. A verified older matching launcher/seed is acceptable; the channel advances independently. Before publishing a patch, also run `tests/invited_launcher_qa.gd` with the actual distributed launcher and `-- --isolated-local-qa "$SEED_PACK" "$PWD/updates/windows"` to verify the new pack retains the private handoff. Never zip a working directory, personal save, server distribution or credential folder. A content patch cannot reorganize an existing installation.

## Publishing a compatible patch

The launcher trusts writes to updates/windows on playable-eldryth-campaign. Treat changes there as executable releases to every tester. Never include credentials, private worlds, host configuration or developer records. Unrelated commits do not publish a patch. Use only assets covered by the distributed notices.

1. Update game/release_info.gd and both export presets. Export with the same Godot 4.8 Windows target to a new pack. For example, run `godot --headless --path game --export-pack "Windows Desktop" "$D/game.pck"` with an absolute output directory.
2. Test the candidate in temporary homes, including a restart from the previous pack using `python3 -B tests/entry_network.py "$D/game.pck" --upgrade-from "$OLD"`. Use compatible protocol and save changes for a rolling transition. Schedule host restarts with backups for incompatible upgrades.
3. Stage a strictly higher build using `python3 -B scripts/windows_channel.py "$D/game.pck" 3015` for the release after 3014. Never reuse a build, even for rollback. The maximum pack is 64 MiB. Review both the JSON and the blob digest. For a new install ZIP, pin the exact base hash and channel build floor in launcher/boot.gd. Prepare the matching native Linux export and its separately pinned PCK tail using the hosting README. Run `node scripts/release_identity.mjs --write` to synchronize the Windows descriptor (will refuse a stale native build), then run `node scripts/release_identity.mjs` and `node tests/release_identity_qa.mjs` before exporting the launcher or staging the authority. This does not deploy anything.
4. Run the checks below. Commit updates/windows/channel.json and updates/windows/game.pck together with verified source on the development branch. Verify the remote blob and current channel. Keep main unchanged. Different CDN cache ages can delay an update. A mismatched pack fails verification and is retried on the next launch.

## Checks

```sh
python3 -B tests/windows_delivery.py
iso=$(mktemp -d /tmp/patch-test-XXXXXX)
XDG_CONFIG_HOME="$iso" XDG_DATA_HOME="$iso" XDG_CACHE_HOME="$iso" godot --headless --main-pack "$LAUNCHER_EXE" --script "$PWD/tests/windows_patch_qa.gd" -- --isolated-local-qa "$PWD/updates/windows"
```

Use an absolute launcher path. To rebuild the launcher, export launcher/project.godot using the Windows Desktop preset and retain the exact original 0.30.15 Eldryth.base.pck alongside it. If replacing the seed, pin its new digest, choose the appropriate build floor, retest offline startup and distribute the new launcher.

## Boundaries

- These are whole Godot content packs. Engine, updater and native changes still require another installer. The Linux supervisor is distributed separately and never patches itself. Headless Windows hosts check on process startup. No session is interrupted to patch.
- Both requests for release data use fixed HTTPS URLs without redirects. Before downloading new code a separate GitHub API check confirms the numeric repository ID. The client checks length and SHA-256 before and after a staged write, and rechecks the selected pack on every launch. Older builds and conflicting IDs cannot replace an installed release. A damaged current cache needs an online repair. Keep the patch cache private to the Windows user.
- Trust rests on GitHub, its repository writers, TLS and the user's local profile. A checksum cannot protect against a compromised publisher. Independent release signing, a protected distribution channel, Windows code signing and Steam integration remain outstanding. No GitHub credentials or hero data are sent. A rate limit or outage can defer a patch.
- The isolated HTTPS test uses a temporary local CA and a copy of the launcher wired only to loopback. The exported launcher test substitutes responses and mounts the actual Windows pack under Linux Godot. Verify real GitHub delivery and relaunch on clean native Windows profiles before broad distribution.
