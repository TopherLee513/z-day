# World generation, saves, and shared-city online plan

## Prototype status

- Barcelona / Ash Market remains the only playable map and works offline.
- The Android opt-in map path now converts bounded OSM roads and building footprints into local metric coordinates and caches each normalized chunk by SHA-256 content hash with source attribution and projection metadata. The current-city pointer stores the hash, and save slots reference it. Imported chunks are not yet connected to simulation navigation.
- Three local slots currently save the deterministic simulation snapshot, RNG state, and route arrays, with a checksum and prior-file recovery copy. The first binary schema only loads on compatible builds; migrations and device lifecycle recovery remain planned.
- Touch, PC mouse/keyboard, and gamepad schemes have separate controls help and input behavior. Platform verification remains outstanding.
- Online remains a design plan. No account service, authoritative game server, or shared world has been deployed. The current backend proposal is Supabase Auth/Postgres for identity and relational shard metadata, with a dedicated C++ server authoritative for simulation; Firebase Auth/Firestore remains a documented alternative.

## Scenario choice

- Keep **Barcelona / Ash Market** as the default, authored, offline scenario. It should launch without location permission or a network connection and remain a reliable fallback.
- Offer **Build a local city** as an optional world-creation path. It uses a user-selected nearby area only after consent, fetches bounded map data, and converts it into the same versioned district format used by bundled scenarios.
- A world is defined by its map chunk, generator version, and seed. Map geometry determines streets, intersections, blocks, and building footprints; the seed determines survivors, infected, loot, rival groups, and starting pressure. This keeps the same city reproducible while allowing distinct runs.

## Generated map pipeline

1. Acquire a bounded OpenStreetMap vector extract or load a bundled extract. Keep the source, retrieval date, license, attribution, query bounds, converter revision, and content hash.
2. Normalize coordinates into a local metric projection. Split road lines at intersections, infer connected blocks, retain building footprints and useful tags, and bound malformed or incomplete shapes.
3. Convert the normalized geometry into navigable simulation cells, building entrances, and renderable city chunks. Roads and building occupancy must come from the same chunk so movement, selection, and visuals agree.
4. Apply a deterministic seed to add the authored survival layer: safehouse, supplies, survivors, infected, factions, and scenario objectives. Use procedural content to fill gaps while protecting authored landmarks and ensuring a reachable start.
5. Cache the normalized chunk by content hash in app-private storage. The default Barcelona scenario is a bundled chunk; local chunks work offline after generation.

Prototype Overpass requests are suitable only for small user-triggered experiments. For wider use, operate a controlled extraction service or use a provider whose availability and terms fit the game. OSM data is ODbL: retain attribution and provenance, and get a licensing review before distributing derived map databases or shared chunks. [OSM attribution guidance](https://osmfoundation.org/wiki/Licence/Attribution_Guidelines) · [OSM produced-work guidance](https://osmfoundation.org/wiki/Licence/Community_Guidelines/Produced_Work_-_Guideline) · [Geofabrik extracts](https://download.geofabrik.de/)

## Three local save slots

Each slot stores one world-state snapshot and a reference to the map chunk. Do not copy large city geometry into every save.

Save envelope fields:

- Magic bytes, schema version, simulation/content version, and checksum.
- Stable world ID, scenario ID, map-chunk content hash, generator version, deterministic seed, and simulation tick.
- Survivors and inventories, settlement and upgrades, building/container depletion, factions and territory, objectives, and progression.
- Slot display metadata: name, scenario/city label, last played, and elapsed in-game time.

The next campaign schema must also carry the active survivor ID, player and rival population caps, home-base/migration state, season/day, separate firewood and construction timber, tree-stand health and regrowth timers, park conversion/farm state, terrain and stable block IDs, and faction goals/training progress. Version these fields together with the world descriptor. Add a migration from the current fixed 5x5 snapshot before enabling the new campaign, or keep old saves pinned to the matching build; do not infer missing terrain or silently relocate a base.

Keep exact device GPS and account credentials out of save files. A local map cache may contain the selected map geometry and its source bounds; it remains app-private, separately clearable, and reusable by slots that reference its hash. If a slot's map chunk is missing, report it and offer a re-fetch or a return to Barcelona rather than silently loading a different city.

Use three visible slots with create/overwrite, resume, and delete actions. Write to a temporary file, flush and verify the checksum, then atomically replace the previous slot while retaining one recovery copy. Validate the schema before loading and add explicit migrations whenever the format changes. Store local data under Godot's writable `user://` path, not in the read-only exported project. [Godot FileAccess](https://docs.godotengine.org/en/4.5/classes/class_fileaccess.html) · [Godot data paths](https://docs.godotengine.org/en/4.5/tutorials/io/data_paths.html)

## Online plan: save cities together

The online goal is a shared survival campaign for people playing in cities around the world. Build it in stages:

1. **Offline foundation:** finish the deterministic simulation contract, three local save slots, map-chunk references, cache recovery, and replayable command logs. Barcelona remains the default. A local map world stays playable offline once cached.
2. **Private co-op prototype:** run the same C++ simulation in a headless authoritative server for one small city district. Friends send validated, tick-stamped commands; the server owns combat, loot, territory, and persistence and sends snapshots/events to Godot clients. Begin with invite-only sessions and a small player cap.
3. **Persistent city shard:** let opt-in players join the same named city-region world. Partition large cities by district, stream nearby state, and use server checkpoints plus a durable event log. Reconnects must restore the same world, not fork a new copy.
4. **Global community:** link regional shards through shared events, rescue goals, supply requests, and city recovery progress. Add public discovery only after identity, reporting, moderation, rate limits, backup/restore, and operating budgets are proven.

Do not make every player simulate one planet-wide real-time world. City shards keep simulation load and moderation manageable while still letting people worldwide contribute to a shared recovery effort in their chosen city. The server accepts a map-chunk ID and supported version; it does not need continuous GPS. Any sharing of OSM-derived map data must preserve the applicable license and attribution. Godot networking offers ENet, WebRTC, and WebSocket transports, but transport choice should follow measured latency and platform support; simulation authority and validation stay in the portable core/server. [Godot high-level multiplayer](https://docs.godotengine.org/en/4.5/tutorials/networking/high_level_multiplayer.html)

## Gates before persistent online release

- Deterministic replay and state-hash agreement across server builds.
- Server validation for every player command; clients cannot set HP, inventory, ownership, or RNG state.
- Reconnect, duplicate-command, stale-tick, rate-limit, server-crash, restore, and version-mismatch behavior.
- Privacy review for location/map selection, retention, account deletion, and public city labels.
- OSM data licensing review for cached and server-shared generated map chunks.
- Capacity, moderation staffing, abuse response, hosting cost, and rollback plan for each shard size.

For optional accounts, Supabase/Firebase trade-offs, profile security, authoritative command handling, and rollout gates, see [online identity and backend plan](online-auth-backend-plan.md).
