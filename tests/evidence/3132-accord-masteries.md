# 3132 Accord Masteries release evidence

## Player-facing change

After sealing the Threefold Accord, equip any complete matched chest/main-hand set and open K. The selected alternate-signature discipline becomes **Accord attuned** and its branch-specific value increases by exactly 50%. This covers all twelve class/discipline combinations while retaining the established shared signature cooldown, safe swapping, range, target, healing and participation rules. Stowing a matched piece removes the bonus immediately.

## Authority and durability

- Power derives only from the authority's completed v17 `accord` receipt, acknowledged v14 gear selection, negotiated loadout support and earned Signature mastery.
- No new ledger version, field, wire row, action, currency, item, art or access policy.
- A legacy client or unmatched/stowed loadout keeps the exact previous discipline amount.
- Never recover a v17 ledger with 3130 or older authority. Exact 3131 remains the compatible recovery floor.

## Verification

- `tests/accord_mastery_qa.gd`: 77 assertions, including all twelve branches, incomplete story, stowed gear, untrained mastery, legacy negotiation, side-effect-free derivation and a real authoritative Forked Lance second-target hit.
- Existing discipline selection/effect suite: 576 assertions.
- Source broad suite: all 19 groups passed.
- Exact 137,799,572-byte PCK SHA256 `723215d68b733efb28a3a5cc0ca0aa08e4b7473b5ac38349bdb4d7306679a3e8` passed export and bridge mount verification.
- All 192 immutable R2 chunks were independently read back and matched their local SHA256 digests; total bytes matched the PCK exactly.
- Exact native pack SHA256 `4ba841845c90ac3f8618f473e565cfed89df9107fe4917917ad156d059b690b2`; corrected 213,627,560-byte executable SHA256 `bc409115df23659eb95e69020f67603ac1ba6edd21d6c4b5fb032b082c28fcb6`.
- Exact 6,332-byte launcher bridge SHA256 `be3ff584759fdde5d5455476deb16665077af834e85969460da7936b96027838` mounted the exported pack and loaded build 3132.
- Final Worker version `4e23adfc-207b-4388-b0fa-f6db1cbde428` and deployment `3dc2d02f-a8b7-43f6-914b-95fe0c7ee8c5` preserved all eight bindings plus the exact SQLite Durable Object/container declaration.

## Live promotion

Fresh pre-promotion state was build 3131 ready/unoccupied with no marker and the development branch exactly at the verified 3131 head. The first reconstructed native candidate exposed an eight-byte embedded Linux pack-length pin mismatch before opening the ledger; its marker was withdrawn, no player/save data was touched, and the corrected executable was independently pinned before a replacement deployment. The final target-pinned restart completed the existing v17 checkpoint handshake and reported build 3132 ready/unoccupied. Public `/health` returned `ready` and the promotion marker was cleared. Existing identities, invitations, 3128 content and 3129 Awakening-audio routes remain intact.

No fresh graphical capture is available in the headless runner. Native Windows GPU/device audio, external two-home reconnect, Steam and measured-scale evidence remain open.
