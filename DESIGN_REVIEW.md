# Radical Origins — art review and production gate

The owner-only [Design Review portal](https://radical-origins-design-review.basicchess8.chatgpt.site) is the durable home for designs and individual revision decisions. Owner decisions and comments are private; do not mirror reviewer identifiers or raw comments into GitHub.

## Release rules

1. Create original concept work for a named asset and register a separate review entry. Keep old revisions and their images. A new or revised concept is pending until explicitly approved.
2. After approval, produce an actual model/turnaround as a new stage with a parent pointing to the approved concept revision. Track original geometry/materials, source and license; import into an isolated project, measure geometry and check attachment/scale. No live game installation.
3. After approval of that model, prepare a separate in-game preview entry linked to that exact model. Distinguish actual game captures from Blender renders and concept images, and provide the preview's controls and testing limitations.
4. Only after explicit approval of the current preview is a new visual asset eligible for normal verified game release. Pending, disapproved, or missing review information is not approval. A changed visual design requires its own review revision.
5. Do not alter the Site's owner-only access, existing records, catalog keys or review history. If another editing session is already preparing the same revision, don't overwrite it or publish different art under the same key. Keep alternative studies isolated until the revision can be registered uniquely.

Gameplay stability, performance, authoritative networking, regression testing and existing-system bug fixes may continue without a new visual review; no new content or asset may bypass the gate. Existing live assets and player progression are unaffected.

## December 19 status

All six original concepts (world and five peoples) were explicitly approved. The Capital Beacon model was approved; its isolated walkable Godot preview is awaiting separate review. U-X13 model revision 1 was rejected; a separate revision 2 has now been published in the existing private site (version 4, pending individual approval). The other four approved people are eligible for model review, not live replacement. An additional curved-armor U-X13 mesh study passed isolated Godot import, but is not a registered decision and must not be installed or substituted for the separately prepared revision. None of this new art is part of release 0.30.66.

### Subsequent owner decision and review (portal version 5)

The owner explicitly approved U-X13 model revision 2. The approved exact model is now presented in a separate playable inspection entry, parent model revision 2, in-game revision 1, pending. The Beacon preview remains pending. The U-X13 revision 1 rejection and all earlier records are retained. No game assets have been installed; the standalone scene is a static-mesh capsule inspection, not a rigged animation or final performance-approved asset. Further rigging/optimization and visual revisions require their own reviews. The portal remains owner-only. See [evidence](tests/evidence/3066-ux13-preview.md).

## December 20 — approvals and integration gate

The Capital Beacon's model v1, standalone preview v1 and world placement preview v2 are explicitly approved. The U-X13 revised model v2 and both static and animated in-game previews v1/v2 are also approved; future production rig fitting or changed visual revisions must stay separately reviewable. Mitpal model v1 disapproved and revised model v2 submitted to the same owner-only portal (pending). All six concepts approved. The approved Beacon model is included in the isolated 3067 source candidate; no new art is installed live. Exact native build and guarded promotion remain outstanding. See [candidate evidence](tests/evidence/3067-beacon-gate.md).

### December 20 — latest production audit

The approved Capital Beacon placement is live since 3067. All six concepts remain approved. U-X13 model v2 and both previews approved; Mitpal model v4 and in-game revisions 1–3 approved, earlier model revisions disapproved; PAX model v1 disapproved. Current decisions remain in the private portal, not mirrored as raw comments. Production integration is not an automatic mesh replacement: test attachment sockets, class motion and LOD on both approved rigs, with separately reviewable changed appearances. No art added in 3068. See [technical audit](tests/evidence/3068-version-probe.md).

### December 20 — PAX model approval

At the start of the 3069 engineering milestone the owner review database explicitly showed PAX model revision 4 approved (revisions 1–3 disapproved); no PAX in-game approval was present. All six concepts remain approved. U-X13 and Mitpal prior approved preview decisions retained. Keep PAX's distinct in-game review separate and preserve old revisions. No new art installed by the TLS recovery milestone. Continue production fitting and actual game preview/approval before release of changed character designs.
