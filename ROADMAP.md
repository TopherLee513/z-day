# Roadmap

Z-Day is a playable 25-block survival strategy prototype. Barcelona-inspired Ash Market is the default scenario; location-generated cities are optional. The current build adds three local save slots, device-specific touch/PC/controller input, and content-addressed map chunks. Keep the portable C++ simulation authoritative and seeded.

## Current build

The game has 25 connected blocks with residential, commercial, and industrial zone identities, a six-person starting crew, 100 infected, individual inventory and equipment, survivor jobs and experience, a five-person Road Crew with first-pass threat response, tower firing, corpse salvage, independent survivor scavenging/barricades, and four neighboring groups. Grocery stores, gas stations, police stations, hospitals, and hardware stores have distinct silhouettes, specialist icons, and building-specific salvage. Four blocks start as dense infected strongholds. The minimap distinguishes ownership, rival territory, outbreak pressure, zones, and frontiers. Captured blocks build visible outposts and perimeter gates; fortifications reduce defender damage, and linked blocks contribute zone-specific resources. Faction crews scavenge according to resource needs, recruit when viable, retreat from threats when weak, use medicine, reinforce territory, and defer expansion near infected. The default Barcelona-inspired Ash Market is offline; local map geometry is cached but does not yet drive playable navigation.

The Android ARM64 debug package is built through scripts/build-godot-exports.sh. Local map lookup now supports device location on Android or manual coordinates on any platform, with status feedback; imported geometry is still cached for future playable-map integration. Save schema migration and generated-map navigation are still future work. Web staging requires an installed Emscripten SDK. Physical Android gameplay and the expanded building presentation still need device verification.

The HUD now keeps more of the city visible beneath translucent controls, moves full survivor readouts into the inspection panel, and identifies doctors, mechanics, cooks, scouts, marksmen, and fighters with skill badges. Rare medical and repair manuals improve the matching survivor skill. Save slots have explicit close/back controls, restore the prior screen after closing, and respond to Escape.

## Next releases

### 1. Living factions and territory simulation

- Start each rival faction with five survivors. Let it recruit unaligned residents from its claimed blocks, with population capacity rising as territory grows.
- [x] Make each faction's expansion pressure depend on its survivors, resources, relationships, and nearby infected. Keep block claims gated by a viable five-person faction and supplies.
- Give factions clear goals such as securing resources, rescuing isolated people, defending a frontier, or joining an ally.
- Allow hostile factions to contest claimed territory. Resolve capture through presence and combat, and merge survivors when factions agree to cooperate.
- Show owners, frontiers, alerts, and relationship changes on the minimap and neighborhood panel.
- Test deterministic expansion, retreat, capture, alliance, defeat, and merge scenarios with seeded core tests.

### 2. Survivor progression and better field decisions

- Give experience for scavenging, fighting, healing, building, and successful expeditions. Tie skill gains to the action performed and show progress to the next level.
- Extend Road Crew from single orders to block-by-block district sweeps. Loot buildings, roadside supplies, and infected remains; return to unload and recover when hurt, tired, or carrying a full pack.
- Make equipment choices understandable. Report weapon and armor tiers, compare found gear, and let the player override automatic equipment.
- Add distinct specialist backgrounds on top of trainable skills. Doctors improve treatment and surgery; nurses stabilize injured people and lower infection risk; mechanics restore vehicles, generators, and pumps; handymen repair defenses and facilities; cooks stretch meals and protect morale; scouts spot threats and worthwhile loot; gunsmiths maintain firearms and ammunition. Generalists can learn these jobs, but a specialist starts with a clear advantage.
- Give specialists useful work that fits the existing two-person building limit. Pair doctors or nurses at a clinic, mechanics at a garage or generator, handymen at a workshop, and cooks at a kitchen. Keep field orders available so a player can pull a specialist into the Road Crew at a real opportunity cost.
- Test progression caps, skill effects, combat retreat, and group orders under injury and infection risk.

### 3. Scavenged supplies, tools, and knowledge

- Separate supplies by use: food and clean water keep people alive; medicine treats wounds and infection; ammunition supports ranged defense; fuel powers future vehicles and generators; timber, scrap metal, parts, cloth, and chemicals feed repairs, construction, and crafting. Keep current wood and meal stockpiles as the early-game foundation.
- Make containers tell a believable story. Refrigerators and pantries favor food, bathroom cabinets and clinics favor medicine, garages and workshops favor tools and parts, offices and schools favor manuals, and vehicles favor fuel, spare parts, and emergency supplies. Deplete each container once as today.
- Add reusable tool equipment with clear jobs: a hand-tool set for repairs, a carpenter kit for construction, a mechanic kit for machinery, a medical bag for field treatment, and a gardening kit for plots. Tools improve action speed or yield; higher tiers last longer. Show condition and avoid breaking a tool in the middle of an action without warning.
- Treat rare instruction manuals as shared settlement knowledge. Manuals unlock recipes, facilities, and safe procedures; survivors study them at home to gain a lasting, bounded bonus in the matching skill. Examples include field medicine, engine repair, carpentry, food preservation, gardening, and firearm maintenance. A manual should be a discovery, not a consumable buff.
- Let expertise and equipment combine without multiplying into runaway output: skill sets the base result, a specialist adds a small role bonus, the right tool improves efficiency, and a manual unlocks an option or gives a modest capped bonus. Surface the source of each bonus in the job and inventory UI.
- Add these as phased work: first model supplies and stockpile delivery; then tools and action feedback; then manual discovery, study, and recipes; finally specialists, facilities, and faction use of the same rules. Keep item IDs and effects deterministic in `z-core` and present names, condition, and hints in Godot.
- Test scarce-resource choices, tool loss/repair, duplicate manuals, interrupted study, specialist reassignment, inventory capacity, and identical results across seeded runs.

### 4. Settlement growth and block identity

- [x] Give blocks residential, commercial, or industrial identities with different loot, settlement yields, recovery, minimap markers, and street props. Residential garden/coops are currently visual markers over the resource bonus; full crop and livestock management remains future work.
- Make each block's building mix, height, and resource specialty distinct. Keep entrances reachable and preserve clear touch selection.
- Extend the first-pass outpost and linked-base system with explicit gate opening/closing, staffed guards, storage, and recovery buildings.
- Expand infected encounters with sight, sound, density, and building access. Towers can protect an area while exposing their occupants to threats.
- Make corpse salvage visible and searchable, with item quality based on infected type and location.

### 5. Saves, performance, and release quality

- Extend the three-slot save prototype with explicit migrations, device lifecycle recovery, and map-chunk existence checks. The current build stores checksummed state and a recovery copy and references map chunks by content hash; its binary layout is only loadable by compatible game builds.
- Preserve Barcelona / Ash Market as the first/default slot scenario and keep it playable without location permission or network access. Local map worlds are optional and remain usable offline after cache.
- Profile the 175-building district and larger populations. Add spatial queries and lower-cost distant simulation where measurements show a need.
- Verify touch targets, lifecycle pause/resume, audio, frame pacing, memory, install, and a complete run on a physical Android device.
- Add hosted Web validation when the Emscripten and Godot Web export environments are available.

### 6. Location-aware real-world districts

- Keep the bundled Barcelona-inspired scenario as the default. Treat current-city generation as an opt-in new-world flow, never a replacement for the default.
- Add a clearly labeled **Use my area** action. Request foreground location only after the player taps it; do not track location in the background. Support manual city/coordinate entry and the synthetic city when location is unavailable or declined.
- Fetch a bounded nearby extract of roads, building footprints, and selected land-use/amenity features. Show the selected area and data source before building the world. Cache the resulting map locally so play continues offline.
- Convert geographic coordinates to a local metric frame, build connected walkable blocks and buildings, then adapt that geometry to the simulation's integer cells. Keep location and network code out of `z-core`.
- Start with a downtown Cincinnati test area and compare real features with the synthetic fixture. Store source, retrieval date, projection, units, attribution, stable IDs, and fallback rules with each map chunk.
- Keep OpenStreetMap queries bounded and cached. Use a provider with an appropriate service commitment or a project-operated data service before broad release; public Overpass servers are shared infrastructure, not an unrestricted production backend.
- Gate expansion on safe navigation, readable map scale, missing-data behavior, privacy review, and Android device performance.

### 7. Shared online city campaigns

- Start from the deterministic save/replay and map-chunk contracts. Run the portable core as an authoritative headless server; clients send validated commands and receive snapshots/events.
- Add guest-first account linking with Supabase Auth/Postgres as the first prototype choice; preserve Firebase Auth/Firestore as an alternative if Godot integration or operating needs favor it. Keep auth and database SDKs out of `z-core`; see the [online identity/backend plan](docs/online-auth-backend-plan.md).
- Prove invite-only co-op in one small city shard before introducing accounts or public matchmaking. Keep city-region shards separate and connect them with global recovery events instead of simulating the whole planet in one real-time instance.
- Add opt-in identity, reconnect, moderation/reporting, abuse controls, durable checkpoints/event logs, backups, restore drills, and published capacity/hosting budgets before a persistent public city world.
- Keep local Barcelona and cached map worlds playable offline. Share only a user-selected city/map chunk needed by the chosen online shard; never stream device location.
- Review ODbL attribution and redistribution duties before sharing OSM-derived chunks between players or hosting them on game servers.

### 8. Long-campaign simulation depth

- Record important events in a deterministic campaign chronicle: rescues, deaths, discoveries, outbreaks, block captures, treaties, raids, and betrayals. Make the history inspectable without requiring players to watch every simulated tick.
- Give survivors a small set of readable traits, relationships, injuries, fears, and personal goals. Let shared danger, successful expeditions, conflict, and time apart change trust and morale; surface the cause before an important order is refused.
- Track infection pressure by block through noise, population, building access, weather, and time since clearing. Let large hordes move between blocks, attract smaller groups, and respond to gunfire instead of respawning on a fixed schedule.
- Give factions distinct policies and memories: secure food, protect families, seek medicine, fortify industrial assets, honor alliances, or exploit weakness. Resolve diplomacy from recent treatment, shared threats, trade, territory, and faction leaders.
- Model supply routes as risk-bearing connections with distance, transport capacity, security, and interruption. Let cities exchange surplus, manuals, medicine, parts, and labor after the local campaign systems work offline.
- Keep the simulation deterministic and event-driven at district scale. Use full detail near the player and scheduled aggregate updates for distant blocks, then test that both paths converge to the same saved campaign state.
- Add a tactical preparation report before stronghold clearance: known infected, entrances, noise risk, line of retreat, required supplies, and likely consequences. Preserve uncertainty where the player has no scout or local informant.

See [location-aware world design](docs/location-aware-world.md) for the proposed phone-to-map flow and provider constraints.
See [world, save, and online plan](docs/world-save-online-plan.md) for map schemas, three-slot behavior, and online service phases.

## Feature workflow

Work serially when features share the simulation model, bridge, or main HUD. Start each feature branch from the latest dev, test its owning layer, integrate it, then begin dependent work. Keep real-world map imports reproducible and offline.
