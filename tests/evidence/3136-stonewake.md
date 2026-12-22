# Stonewake Bastion · 0.31.36

The shared world now mounts the approved Stonewake R2 craft halls, trading hall and spirit well. Ten hall placements and one well use the existing settlement in region 5. The Waystation remains the starting area. The buildings are exterior landmarks. This release carries forward the 3135 Awakening controls and audio changes.

## Packaged scene

Godot 4.8 rendered these captures from the exported game pack with its actual terrain, lighting, props and eight local character instances. These are Linux software renders. Native Windows frame rates and eight simultaneous network clients remain unverified.

![Craft halls and well](3136-approach.webp)

![Eight characters at the square](3136-square.webp)

![Eleven placements from above](3136-above.webp)

[Far view](3136-far.webp) · [Return after unloading](3136-return.webp)

## Checks

- Matched all four GLB digests to the Stonewake R2 verification manifest. Source scene passed 4,114 checks including export. The mounted pack passed all 4,113 runtime checks. Validated 178,456 mesh triangles and 129 material surfaces including 99 with imported detail levels.
- All 44 wall sweeps stopped movement on client and authority and blocked attacks. Each of 44 previously occupied interior samples could escape. Tested the main street, lateral access, alleys and hearth at three player radii. Eight actors ran 240 CPU updates with median 252 and p95 359 microseconds in the mounted pack.
- The camera approached, passed the square, pulled out and returned. All 11 instances were freed at distance and loaded again. The eight-actor software render measured medians of 141 ms on approach, 122 ms at the square and 123 ms on return. Mesa reported two 349,524-byte texture allocations at process exit, also seen with 3135. Shader caching was unavailable in this QA directory. GPU profiling remains open.
- Tidewatch passed 4,002 checks. Accord techniques passed 66. Both campaign and authority suites passed against the exact pack with the assertion-enabled engine. The standalone Linux release executable strips assert expressions which the developer test uses to set up players. Its test-only authority flag crashed on both 3133 and 3136. The executable started normally through the dedicated secure entry point using isolated credentials and completed a verified loopback TLS 1.3 handshake.
- A synthetic v16 ledger advanced to v17. Two complete characters and one new award per step survived cold reads through 3133 → 3136 → 3133 → 3136. No live save was used. All 200 private parts matched length and SHA-256 after readback. Both launcher locations carry the same 6,332-byte bridge. A cached mount checked the full digest and loaded build 3136.

## Reproduction

[Source delta](../../updates/candidates/3136-stonewake.patch) · [Release pins](../../updates/candidates/3136.json) · [Implementation tracker](../../docs/implementation.md)

Apply the delta to the recorded cumulative parent. Restore the four assets from the approved Stonewake R2 project into game/assets/stonewake_r2, verify APPROVED_SHA256SUMS.txt and reimport before a Windows Desktop full pack export. Keep the game payload in authenticated storage. The testing scripts are under tests/visual3136. Use a fresh XDG_DATA_HOME for each suite and pass --isolated-local-qa.
