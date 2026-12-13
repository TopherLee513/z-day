# Roadmap

Z-Day is a playable 25-block survival strategy prototype. The immediate goal is a coherent settlement loop where recruiting, scavenging, equipment, territory, and faction behavior reinforce one another. Keep the portable C++ simulation authoritative, seeded, and covered by headless tests.

## Current build

The game has 25 connected blocks, seven buildings per block, a six-person starting crew, 100 infected, individual inventory and equipment, survivor jobs and experience, Road Crew scavenging, tower firing, corpse salvage, four neighboring groups, and a minimap-based settlement action. Settling a block costs ten food and ten wood and requires five survivors. Food, lumber, and defense specialties reward different blocks.

The Android ARM64 debug package is built through scripts/build-godot-exports.sh. Web staging requires an installed Emscripten SDK. Physical Android gameplay and the expanded building presentation still need device verification.

## Next releases

### 1. Living factions and territory simulation

- Make each faction's expansion pressure depend on its survivors, resources, relationships, and nearby infected.
- Give factions clear goals such as securing resources, rescuing isolated people, defending a frontier, or joining an ally.
- Allow hostile factions to contest claimed territory. Resolve capture through presence and combat, and merge survivors when factions agree to cooperate.
- Show owners, frontiers, alerts, and relationship changes on the minimap and neighborhood panel.
- Test deterministic expansion, retreat, capture, alliance, defeat, and merge scenarios with seeded core tests.

### 2. Survivor progression and better field decisions

- Give experience for scavenging, fighting, healing, building, and successful expeditions. Tie skill gains to the action performed and show progress to the next level.
- Improve Road Crew behavior with explicit roles, threat responses, return-to-shelter decisions, fatigue limits, and safer routes.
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

### 5. Downtown Cincinnati map pilot

- Keep the synthetic district as the fast test fixture.
- Build an offline converter that records source, date, projection, units, attribution, stable IDs, and fallback rules.
- Import a small downtown Cincinnati sample and compare navigation, footprints, building heights, and performance against the synthetic district.
- Expand geographic coverage only after the prototype remains readable and responsive on target hardware.

## Feature workflow

Work serially when features share the simulation model, bridge, or main HUD. Start each feature branch from the latest dev, test its owning layer, integrate it, then begin dependent work. Keep real-world map imports reproducible and offline.
