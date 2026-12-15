# World generation, saves, and shared-city online plan

## Prototype status

- Barcelona / Ash Market remains the only playable map and works offline.
- The location-based map generator was retired because its previews did not produce playable navigation. Barcelona / Ash Market is the playable authored map; the next map work expands it with authored urban and suburban neighborhoods.
- Three local slots currently save the deterministic simulation snapshot, RNG state, and route arrays, with a checksum and prior-file recovery copy. The first binary schema only loads on compatible builds; migrations and device lifecycle recovery remain planned.
- Touch, PC mouse/keyboard, and gamepad schemes have separate controls help and input behavior. Platform verification remains outstanding.
- Online remains a design plan. No account service, authoritative game server, or shared world has been deployed. The current backend proposal is Supabase Auth/Postgres for identity and relational shard metadata, with a dedicated C++ server authoritative for simulation; Firebase Auth/Firestore remains a documented alternative.

## Scenario choice and authored worlds

- Keep **Barcelona / Ash Market** as the default, authored, offline scenario. It should launch without location permission or a network connection and remain a reliable fallback.
- Keep world creation within the authored scenario set. A world is defined by a stable world ID, descriptor version, and seed. Authored geometry determines streets, intersections, blocks, terrain, and building footprints; the seed determines survivors, infected, loot, rival groups, and starting pressure.
- Expand the Barcelona-inspired map from its dense Eixample core into mixed-use neighborhoods and lower-density suburbs. Preserve the existing 5x5 Ash Market fixture and migrate save data explicitly when world descriptors change.

## Authored map pipeline

1. Define neighborhood templates and authored block variants: dense Eixample, mixed-use avenues, row-house streets, detached-home streets, parks, and woodland edges.
2. Describe walkable cells, terrain, road connections, building footprints, entrances, occupancy, zone, and stable identities in the portable simulation contract.
3. Render those descriptors in Godot with modular assets and varied props. Scene art must not invent collision, routes, or occupancy independently.
4. Apply a deterministic seed to populate supplies, survivors, infected, factions, and scenario pressure while keeping the authored topology and landmarks stable.
5. Bundle and version world descriptors with the campaign. Saves reference the world ID and version; migrations must preserve stable entities or explain incompatibility.

If an external map-data experiment is revisited, keep it outside runtime campaign generation and review source provenance, accuracy, and licensing before using any derived assets.

## Three local save slots

Each slot stores one world-state snapshot and a reference to the authored world ID/version. Do not copy static city geometry into every save.

Save envelope fields:

- Magic bytes, schema version, simulation/content version, and checksum.
- Stable world ID and descriptor version, scenario ID, deterministic seed, and simulation tick.
- Survivors and inventories, settlement and upgrades, building/container depletion, factions and territory, objectives, and progression.
- Slot display metadata: name, scenario/city label, last played, and elapsed in-game time.

The next campaign schema must also carry the active survivor ID, player and rival population caps, home-base/migration state, season/day, separate firewood and construction timber, tree-stand health and regrowth timers, park conversion/farm state, terrain and stable block IDs, and faction goals/training progress. Version these fields together with the world descriptor. Add a migration from the current fixed 5x5 snapshot before enabling the new campaign, or keep old saves pinned to the matching build; do not infer missing terrain or silently relocate a base.

Keep account credentials out of save files. Validate that a save's world ID and descriptor version are available before loading it; offer a compatible build or a new campaign rather than silently loading a different map.

Use three visible slots with create/overwrite, resume, and delete actions. Write to a temporary file, flush and verify the checksum, then atomically replace the previous slot while retaining one recovery copy. Validate the schema before loading and add explicit migrations whenever the format changes. Store local data under Godot's writable `user://` path, not in the read-only exported project. [Godot FileAccess](https://docs.godotengine.org/en/4.5/classes/class_fileaccess.html) · [Godot data paths](https://docs.godotengine.org/en/4.5/tutorials/io/data_paths.html)

## Online plan: save cities together

The online goal is a shared survival campaign for people playing in cities around the world. Build it in stages:

1. **Offline foundation:** finish the deterministic simulation contract, three local save slots, authored world references, recovery, and replayable command logs. Barcelona remains the default and all campaign maps work offline.
2. **Private co-op prototype:** run the same C++ simulation in a headless authoritative server for one small city district. Friends send validated, tick-stamped commands; the server owns combat, loot, territory, and persistence and sends snapshots/events to Godot clients. Begin with invite-only sessions and a small player cap.
3. **Persistent city shard:** let opt-in players join the same named city-region world. Partition large cities by district, stream nearby state, and use server checkpoints plus a durable event log. Reconnects must restore the same world, not fork a new copy.
4. **Global community:** link regional shards through shared events, rescue goals, supply requests, and city recovery progress. Add public discovery only after identity, reporting, moderation, rate limits, backup/restore, and operating budgets are proven.

Do not make every player simulate one planet-wide real-time world. City shards keep simulation load and moderation manageable while still letting people worldwide contribute to a shared recovery effort. The server accepts a supported authored world ID and version. Godot networking offers ENet, WebRTC, and WebSocket transports, but transport choice should follow measured latency and platform support; simulation authority and validation stay in the portable core/server. [Godot high-level multiplayer](https://docs.godotengine.org/en/4.5/tutorials/networking/high_level_multiplayer.html)

## Gates before persistent online release

- Deterministic replay and state-hash agreement across server builds.
- Server validation for every player command; clients cannot set HP, inventory, ownership, or RNG state.
- Reconnect, duplicate-command, stale-tick, rate-limit, server-crash, restore, and version-mismatch behavior.
- Privacy review for any optional coarse city-region selection, retention, account deletion, and public city labels.
- World bundle versioning, size, compatibility, and content licensing review.
- Capacity, moderation staffing, abuse response, hosting cost, and rollback plan for each shard size.

For optional accounts, Supabase/Firebase trade-offs, profile security, authoritative command handling, and rollout gates, see [online identity and backend plan](online-auth-backend-plan.md).
