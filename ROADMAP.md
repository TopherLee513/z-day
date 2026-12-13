# Roadmap

Z-Day is a playable 25-block survival strategy prototype. The immediate goal is a coherent settlement loop where recruiting, scavenging, equipment, territory, and faction behavior reinforce one another. Keep the portable C++ simulation authoritative, seeded, and covered by headless tests.

## Current build

The game has 25 connected blocks, seven buildings per block, a six-person starting crew, 100 infected, individual inventory and equipment, survivor jobs and experience, Road Crew scavenging, tower firing, corpse salvage, four neighboring groups, and a minimap-based settlement action. Settling a block costs ten food and ten wood and requires five survivors. Food, lumber, and defense specialties reward different blocks.

The Android ARM64 debug package is built through scripts/build-godot-exports.sh. Web staging requires an installed Emscripten SDK. Physical Android gameplay and the expanded building presentation still need device verification.

## Next releases

### 1. Living factions and territory simulation

- Start each rival faction with five survivors. Let it recruit unaligned residents from its claimed blocks, with population capacity rising as territory grows.
- Make each faction's expansion pressure depend on its survivors, resources, relationships, and nearby infected. Keep block claims gated by a viable five-person faction and supplies.
- Give factions clear goals such as securing resources, rescuing isolated people, defending a frontier, or joining an ally.
- Allow hostile factions to contest claimed territory. Resolve capture through presence and combat, and merge survivors when factions agree to cooperate.
- Show owners, frontiers, alerts, and relationship changes on the minimap and neighborhood panel.
- Test deterministic expansion, retreat, capture, alliance, defeat, and merge scenarios with seeded core tests.

### 2. Survivor progression and better field decisions

- Give experience for scavenging, fighting, healing, building, and successful expeditions. Tie skill gains to the action performed and show progress to the next level.
- Extend Road Crew from single orders to block-by-block district sweeps. Loot buildings, roadside supplies, and infected remains; return to unload and recover when hurt, tired, or carrying a full pack.
- Make equipment choices understandable. Report weapon and armor tiers, compare found gear, and let the player override automatic equipment.
- Test progression caps, skill effects, combat retreat, and group orders under injury and infection risk.

### 3. Settlement growth and block identity

- Make each block's building mix, height, and resource specialty distinct. Keep entrances reachable and preserve clear touch selection.
- Turn settled blocks into useful outposts with storage, guards, recovery, and local production. Make their perimeter a real defense commitment.
- Expand infected encounters with sight, sound, density, and building access. Towers can protect an area while exposing their occupants to threats.
- Make corpse salvage visible and searchable, with item quality based on infected type and location.

### 4. Saves, performance, and release quality

- Add versioned save and resume, including deterministic simulation state, faction ownership, inventories, and campaign objectives.
- Profile the 175-building district and larger populations. Add spatial queries and lower-cost distant simulation where measurements show a need.
- Verify touch targets, lifecycle pause/resume, audio, frame pacing, memory, install, and a complete run on a physical Android device.
- Add hosted Web validation when the Emscripten and Godot Web export environments are available.

### 5. Location-aware real-world districts

- Add a clearly labeled **Use my area** action. Request foreground location only after the player taps it; do not track location in the background. Support manual city/coordinate entry and the synthetic city when location is unavailable or declined.
- Fetch a bounded nearby extract of roads, building footprints, and selected land-use/amenity features. Show the selected area and data source before building the world. Cache the resulting map locally so play continues offline.
- Convert geographic coordinates to a local metric frame, build connected walkable blocks and buildings, then adapt that geometry to the simulation's integer cells. Keep location and network code out of `z-core`.
- Start with a downtown Cincinnati test area and compare real features with the synthetic fixture. Store source, retrieval date, projection, units, attribution, stable IDs, and fallback rules with each map chunk.
- Keep OpenStreetMap queries bounded and cached. Use a provider with an appropriate service commitment or a project-operated data service before broad release; public Overpass servers are shared infrastructure, not an unrestricted production backend.
- Gate expansion on safe navigation, readable map scale, missing-data behavior, privacy review, and Android device performance.

See [location-aware world design](docs/location-aware-world.md) for the proposed phone-to-map flow and provider constraints.

## Feature workflow

Work serially when features share the simulation model, bridge, or main HUD. Start each feature branch from the latest dev, test its owning layer, integrate it, then begin dependent work. Keep real-world map imports reproducible and offline.
