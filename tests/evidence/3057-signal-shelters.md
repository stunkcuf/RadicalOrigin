# 0.30.57 — shared roadside signal shelters

Three optional structures on the existing continuous outdoor terrain: Bellstone
(Wayfarer tonic), Eastbank (Dawnleaf), Northroad (Sunresin). Both posts must be
lit within 24 seconds; the cache stays open for another 24 seconds. One
normal supply reward for the first eligible successful collector. The shared
rest is 180 seconds. No mandatory gates, teleportation, quest prerequisites,
or new persistent data fields. Signals and caches reset on authority restart;
earned supplies do not. Existing wildlife remains outside the shelter footprint.

## Evidence
- Source and exact exported Windows-format pack: terrain/road clearance, all
  three interactions and reward types, shared timer, duplicate and distance
  guards, old-client and travel/downed guards, full stock and failed durable
  transaction, protocol validation, transient state and cold stock.
- Actual freshly created character walked to Bellstone using keyboard input,
  activated west/east, observed open art and prompt, claimed exactly one tonic,
  observed cooldown, quit and resumed with earned tonic.
- Exact pack self-test and field-reward, wilderness, roadside-patrol, enemy-cast
  regressions passed. The prior launcher installed exact hashed game data,
  rejected corrupt/partial/nonpublisher replacements and repaired offline cache.
- Both candidate and exact prior recovery Worker module fixtures passed; Linux
  authority export verified against the pinned prior engine and embedded-pack
  structure. The Windows-format pack is not a native Windows execution test.

- Exact native TLS realm: 3056 -> 3057 -> cold 3057 -> 3056 recovery ->
  3057 forward. Concurrent Rook (3056), Aster and Briar (3057) approached
  the same site using keyboard controls. Aster activated west, Briar east;
  Rook could not claim invisible content; Aster earned precisely one tonic,
  Briar observed the shared cooldown. Fresh 3057 clients on 3056 saw no
  phantom art or supplies. Exact v14 ledgers, gear and progression and
  nondecreasing world/personal fog across every restart; Rook's new resin
  earned on 3056 persisted forward. One old recovery client reported a
  nonfatal two-object shutdown warning, not a gameplay/transaction failure.
- All 22 immutable private R2 chunks matched byte-for-byte, and existing
  runtime, handlers, binding identities, and seven modules matched staged
  Worker version 38 (not deployed at this point).

## Outstanding verification
Guarded production promotion remains pending. No desktop display was available for genuine screenshots.
Native Windows external network and capacity/soak testing remain outstanding.
