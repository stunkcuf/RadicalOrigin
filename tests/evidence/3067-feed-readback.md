# 3067 post-publication readback

The immutable release commit `18f3ca1a4d5fc858ab46eb48cfde05843f827296` was read back from the development branch. Its channel and launcher floor/base pins agree on build 3067. Both raw GitHub binary downloads at that commit were retrieved in full and compared byte-for-byte against isolated tested artifacts:

- Windows game.pck: 8,024,512 bytes; SHA-256 `dfa3c2c2379fa7f6a51795d507994728c3e966b40ef87871def1c190fe3df919`; Git blob `9d5d3c63d7262e007e8e2628bec50481da3ea708`.
- Linux authority-tail.pck: 8,024,520 bytes; SHA-256 `0957d3cc436dcc0a151cf05f8ddca1fb4543288003806272d25df8a58c3a7518`; Git blob `1af6d78d88dd8cbf0918c0afd645fb5d69384da6`.
- Branch raw channel returned actual 3067 JSON; approved asset Git blob matched original reviewed GLB.

Validated backup ZIP `RadicalOrigins-0.30.67-Live-Windows-Content-Backup.zip`, 45446843 bytes, SHA-256 `6fe0bf7f13fd9f44d78cb33d8f89b8bea151a1897ed69e2ded5d642a04f18768`, was saved to the owner's Library. ZIP CRC and exact PCK/channel checks passed; Godot Windows runtime has PE signature and notices. Optional offline Beacon review is distinct from production entry: existing invited launcher remains the way to join. No additional invite or player data in archive. No native Windows execution or screenshots due to unavailable display; actual cross-home proof not claimed.
