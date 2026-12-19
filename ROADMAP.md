# Radical Origins development roadmap

Updated December 18, 2026 (Pacific). Current milestone: Eldryth 0.30.16 — six roaming wilderness patrols, tested Windows client pack and matching hosted native Linux authority. Last verified hosted build: 3016 (Cloudflare wake at 11:07 PM Pacific). Two-home Windows gameplay and reconnect remain pending.
Scope: a single persistent science-fantasy world in which players explore naturally and follow the original story together or independently. Build geography first, then settlements, people and adventures. Preserve existing heroes and campaign saves. Release gates below require demonstrated results; there is no estimated percentage of completion.

## 1. One shared world and reliable entry — In progress

**Done**
- Windows launcher with one Start Game flow, invited installation identity, automatic game-pack updates and realm hero creation/resume.
- Authoritative private Eldryth, distinct personal inventories/story/fog, local TLS gateway admission, disconnect recovery and cold-backup recovery tested.
- Creator reported playing with a friend on the hosted test.
- Matching hosted authority candidate prepared: immutable game-pack overlay, atomic pre-upgrade hero and seat checkpoint, independent private-archive readback guard and fail-closed startup. Real local bridge passed 3011 → 3012 → 3011 and 3012 → 3013 → 3012 and 3013 → 3014 → 3013 with both saved heroes; no live changes.

- 0.30.15: actual game/authority build identity travels in a backwards-compatible map packet; inventory reports client build, realm build and trail service availability. Older authority reports an unknown build. Exact size/digest/build checks now prevent a mismatched release descriptor. Local 3015/3015 and 3015/3014 TLS two-client admission and cold restore passed. Matching test used two independent automatic installations, a fresh authority disk and new TLS certificate; individual heroes, story, fog and commission recovered. Invalid tickets and duplicate admission refused.

- Exact production 0.30.2 executable recovered from all 51 private immutable chunks and both hashes matched. Its release engine rejects --main-pack; recovered its template and exported 3015 natively with Godot. Cold upgrade between the two native executables retained both heroes and ledger, story, fog and commission. Real local bridge with exact reconstructed native executable passed forced loss, automatic rejoin, stall and busy-slot recovery. A disposable two-hero snapshot round-tripped through the actual private R2 bucket; its original and returned bytes matched and the disposable object was removed. All nine native tail chunks read back byte-identically. Active Worker deployment version 9 now points to the matching native 3015 authority. All seven served code modules matched repository source; original namespace, storage, bindings, expiry and route were retained.

- 10:32 PM Pacific: existing named Cloudflare realm started successfully using 3015. The public health endpoint returned ready; an authorized internal WebSocket probe returned 101, invalid ticket returned 403, a private pre-upgrade checkpoint existed before the new instance started, and all seven served modules matched source. Only the existing five-minute probe setting changed; the original deadline, resource bindings, runtime and access stayed unchanged. Redacted [readiness observation](hosting/cloudflare/evidence/3015-readiness.json) and offline validator reject stale or contradictory evidence; no hero was created or used by the probe.

- Fresh graphical integration using the exact native 3015 authority, exported Windows pack on Linux, two isolated installation identities and a real local TLS gateway: both new heroes entered together, accepted a commission, walked to story dialogue/memory, and resumed with the original character, personal story, fog and commission on a fresh authority disk and certificate. Invalid, untrusted and duplicate admission refused. Screenshots captured and inspected. 26 inconsistent readiness observations rejected.

- 0.30.16: all nine immutable native chunks were uploaded and read back byte-identically, and the idle hosted realm was promoted at 11:06 PM Pacific. At 11:07 PM: ready HTTP 200, authenticated internal WebSocket 101, invalid ticket 403, private pre-upgrade checkpoint before startup, all seven served modules matched. Existing bindings, runtime, access and expiry preserved. [Promotion evidence](hosting/cloudflare/evidence/3016-promotion.json), [readiness evidence](hosting/cloudflare/evidence/3016-readiness.json). Offline checks reject inconsistent records. Fresh actual graphical two-client local TLS integration verified character selection, story memory, commission, private survey and cold reconnect on the exact 3016 native authority; not an external Windows test.

**Next**
1. Confirm separately networked Windows clients can launch, select their heroes, meet, earn different rewards, exit and reconnect with the same identities/progression.
2. Record the build numbers, real test conditions and retained progress without publishing secrets.
3. Keep future native releases paired with the Windows channel. Promote only with preserved bindings during idle maintenance; verify costs and rollback. [Authority upgrade checklist](hosting/cloudflare/README.md).

**Blocked**
- No independently documented two-home Windows reconnect run yet. Existing invite and access settings remain unchanged. Hosted readiness does not prove either existing player's current account or save contents. The named instance may sleep again after the bounded check; invited players wake it on normal login. Prior 0.30.2 deployment remains available for code rollback.
- Cloudflare billing usage, subscriptions and spend policy reads returned HTTP 403 (missing Billing Read). Existing-resource read/write operations used the user's existing hosted playtest budget authorization; actual billing unverified. No new product, hosting plan, domain, policy or identity purchases. The original native executable is now verified and the incompatible overlay was replaced with a reconstructed self-contained Linux export.
- Initial hosted test window closes December 19, 2026, 3:22 PM Pacific. Continuing hosting beyond that window requires a sustainable approved arrangement. No unauthorized purchase or access changes.

- 3016: matching native 3016 cold upgrade from the exact native 3015 predecessor passed in isolated directories; both automatic installations, identities, story, survey, commission and private ledger recovered on new disk/certificate. Invalid and duplicate admission remained refused. A client-only update does not introduce new server-side threats.

## 2. Discovery, geography and co-op adventures — In progress

**Live playtest feedback:** a player reported extremely sparse wilderness and no way to return to town. A requested read-only saved-position lookup located the affected terrain near X -1043, Z -1666 (roughly 954 units from the nearest discovered settlement and 31 units from the Timberback patrol). This reproduces the sparse-encounter problem in a long travel leg. Add intentional safe settlement recall and distribute encounters across the entire connected wilderness rather than only along fixed routes; do not reset or reposition an established hero without a player action.

**Done**
- Traversable shared surface, seven regional hearths with varied terrain, personal expanding survey/fog, compass/minimap, story and optional routes.
- Shared Glassrun tether rescue; Neri leads players through a connected rescue and gathering/forge journey.
- 0.30.10: optional Waystation meeting, fixed ally rally and walk-back after reconnect, with a visible Star Lantern and resumed personal route.
- 0.30.11: regional terrain chart, optional click-to-pin walking detours, and Skybreak Lens, Windharp Stones, Pilgrim’s Arch landmarks. A new hero walked to a pin and a landmark and retained survey after rejoin. Existing authority and save formats unchanged.
- 0.30.12: six optional wilderness hunts with distinct threat strengths, terrain-aligned foes and attack shapes, shared contributor rewards, bounded spawn/despawn and per-traveler enemy views. Matching authority verified locally; now deployed as part of 3015, awaiting live confirmation.
- 0.30.13: seven optional trail camps across the connected surface, heal/forge in place, named map/radar hints, original canopy and terrain clearing, two deeper hunt territories. Local newcomer walked to two hunts, crafted with earned Aether, exited and resumed the same hero, gear and fog. Old authority does not advertise camp services.

- 0.30.14: accept, craft and deliver a commission at any trail camp; 21 shared Lumenstone deposits reform on a timer, and gold guidance spans the wilderness. Full isolated new hero journey and resume passed. Two-player resource contention and cross-camp delivery verified by authority simulation. Matching 3014 authority required.

- 0.30.16: six roaming patrols supplement eight fixed wilderness hunts. Optional territorial threats patrol, react to nearby travelers, give readable attack tells, chase within a bounded territory, return, and reform after 90 seconds. Health and attack strength increase deeper in the wilderness. Two contributing heroes earned one Aether each, a spectator earned none; detour, retreat, cooldown, existing wire format and ledger reload verified. Graphical isolated playtest walked into an encounter, fought and earned Aether, checked the inventory, exited and resumed. The long travel leg was staged for those captures; a separate unstaged headless input journey walked from Waystation to the ridge, earned Aether and verified private fog and hero after resume. No new save keys, third-party assets or artificial travel gates.

**Next**
1. Build routes with multiple destinations, wilderness separating communities, natural barriers, visible danger and meaningful off-road discoveries.
2. Build on eight wilderness hunts and seven field shelters with richer wildlife, linked hamlets, varied gathering, ecology and reasons to explore with a friend. Avoid repetitive gate-driven progression.
3. Verify a full newcomer journey without external instructions, including finding and completing a quest, taking a detour, returning and planning the next expedition.

## 3. Combat, identity, story and economy — In progress

**Done**
- Five faction identities, four playable combat classes, personal story advancement, enemy tells, shared combat credit and revive interaction.
- Item gathering, field bag, commissions, forge, relics and persistent equipment; class combat and story regression checks.
- Original procedural art and tracked commercially reusable assets.

**Next**
1. Expand distinct race/class silhouettes, enemy ecology and animation quality, and make combat roles complementary.
2. Connect drops, gathering, crafting, equipment and economic sinks into coherent progression. Test repeatable rewards against early farming exploits.
3. Give NPCs stronger reasons to exist and integrate deeper Eternal Order and faction arcs into exploration, with meaningful choices.

## 4. Windows and Steam release readiness — In progress

**Done**
- Root-level executable and fallback pack ZIP. Integrity-checked update channel, offline recovery, rejection of bad updates and local HTTPS delivery tested.
- Isolated Godot 4.8 tests of exported Windows game data on Linux. Actual gameplay captures.
- Build 3016 Windows ZIP and integrity-checked previous launcher update tested on Linux; native Windows still pending. Details, regression coverage and controls: [game README](game/README.md).

**Next**
1. Native Windows install/upgrade/exit/resume, graphics and input on representative hardware. Test lower settings and measure frame time, memory and loading.
2. End-to-end session QA and accessibility/readability review, fix crashes, leaks and onboarding failures. Software-rendered captures still report texture leaks on shutdown (four 349,524-byte textures in 0.30.15 after exit/rejoin, also observed in 0.30.16 graphical QA); investigate and track on native graphics.
3. Package/validate launcher and game for Steam, integration testing, release checklist, licensing and store assets. A Windows ZIP alone does not establish Steam readiness.

## 5. Persistent authoritative multiplayer at scale — In progress

**Done**
- Private playtest authority with shared world state and separate progression; 0.30.12 isolated eight-client test, ninth admission refused, three-zone travel and reunion verified.
- Local TLS admission, authority restart, profile/fog recovery and local storage contract tests. New cold-upgrade candidate preserves separate save data while verifying immutable pack and checkpoint in local tests. 0.30.12 passed a matching authority crash/rejoin and separate prior-authority (0.30.11) cold-restore compatibility tests. 0.30.13 passed eight simultaneous distant encounters inside the existing eight-resident cap and separate 3012 TLS authority cold restore. 0.30.14 passed two-hero TLS admission and cold restoration on a local 3013 authority, as well as the 21-deposit resource contention test.

**Next**
1. Measure latency, tick time, bandwidth and memory under increasing concurrent movement/combat, then long-duration session and reconnect tests.
2. Harden identity, abuse resistance, moderation, backup/restore and operational monitoring. Protect existing identities.
3. Design geographical interest management and persistent world capacity based on profiling, integrating any distributed simulation without splitting the player's world.
4. Validate independent hosting resilience, recovery and measured scale before calling this a full MMO.

## Hourly development reports

Each run should start from the latest development branch head, choose the highest-impact playable change, use isolated saves for tests, preserve main and unrelated work, and verify source changes on the remote branch. Report evidence, walkthrough, fresh in-game pictures when capture works, build links, what is done/in progress/next/blocked and the next major milestone. Distinguish local test evidence, hosted service evidence and real external Windows play. Do not invent release dates, scale measurements or test outcomes.
