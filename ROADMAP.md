# Roadmap

Z-Day is shifting from an RTS-style settlement prototype toward a personal survivor campaign: control one survivor in the field, let companions and communities act autonomously, and make scarce food, medicine, fuel, territory, and trust shape a long campaign. Barcelona-inspired Ash Market stays the bundled offline scenario while the world and control model evolve.

## Current prototype

- Godot 4.5 client with a portable deterministic C++ simulation.
- A 176x156 traversable world centered on the original 5x5 Barcelona-inspired district with 175 buildings, 100 infected, named survivors, four rival groups, two discoverable dog companions, local saves, loot, combat, jobs, territory, and three input schemes. Version 7 saves preserve installed base utilities and migrate version 6 and earlier saves.
- A small home crew and a five-person Road Crew use RTS-style select and move controls. The player can inspect the wider roster; one-at-a-time survivor possession is the planned campaign model.
- Food, timber, medicine, and equipment exist. The current timber stockpile is also the provisional winter fuel supply.
- Gardens, clinics, workshops, and kitchens exist. Seasons and daily winter fuel pressure are being introduced; distinct firewood, woodland regrowth, park conversion, and headquarters relocation are not yet implemented. Outer grass, scrub, scattered trees, and rocks are presentation props for now; terrain collision and renewable harvesting must be added through the shared simulation contract.
- Books, cards, CDs, batteries, and handheld games are salvageable comforts. Rare generators, solar panels, and water tanks can be looted and installed at home; weather has a deterministic storm schedule and visible rain/lightning effects.
- Factions already scavenge, recruit within a territory-based cap, gain skills from work, build, and attempt expansion. Expansion ordering and the strength of their long-term plans need continued tuning.
- Location-based map generation has been retired because it did not produce a playable world. Online identity, multiplayer, and Play Store billing are not implemented.

## Product decisions

1. **Offline campaign first.** No login is required for the paid single-player campaign or local saves.
2. **One active survivor.** Directly control one character. Companions follow role-aware orders and can be switched at safe or tactical moments. Territory, beds, food, and security constrain population; cap formulas will be tuned through campaign playtests.
3. **Autonomous communities.** Player and rival factions recruit, train, forage, fortify, trade, migrate, form alliances, and fight without scripted waves or player supervision.
4. **A city beside wild land.** Grow the map beyond the current 5x5 block grid. Keep a dense urban core and add connected grassland, woodland, and parks. Parks offer high-value farm space; forests regrow on deterministic timers and supply separate construction timber and heating fuel.
5. **Readable low-poly 3D.** Prioritize recognizable survivor silhouettes, unique clothing, useful buildings, vegetation, seasonal color, weather, and mobile performance. Keep the viewport clear and details in focused menus.
6. **One-time paid mobile release as the target.** Keep the complete offline campaign in the purchase. Evaluate optional Google Play Games sign-in for online identity after the campaign and save contracts stabilize. Do not add mandatory login or pay-to-win progression.
7. **Online only after proof.** First validate invite-only city-shard co-op with a server-authoritative C++ simulation. A persistent shared-city game needs moderation, account deletion, privacy, recovery, licensing, and a sustainable hosting budget.

## Milestones and dependencies

### A. Survival essentials — current implementation phase

- Guarantee an available survivor staffs the kitchen and clinic before optional jobs; choose the best cook and medic, then staff other roles by aptitude.
- Make rival expansion a higher priority than perimeter upgrades when a faction can safely afford a frontier. Let new territory raise its housing/population cap, then recruit and continue training.
- Require a Workshop survivor with Carpentry 2+ to upgrade an outpost into a strong perimeter. Explain the requirement in the territory panel.
- Run a deterministic four-season year. Garden growth and yield vary by season; winter consumes wood for heat and harms morale/fatigue when fuel is short. Display season and next-day fuel need.
- Test essential staffing, reassignment, carpenter gating, faction expansion/recruitment, seasonal boundaries, and repeated seeded runs.

### B. World ecology and settlement economy

- Replace remaining fixed 5x5-only assumptions with versioned world dimensions, stable block IDs, terrain kind, walkable cells, zones, parks, and woodland patches. Keep the Ash Market 5x5 core as a synthetic compatibility fixture for routine tests.
- Expand the current scenic wilderness ring into authoritative, connected terrain and resource nodes. Preserve readable routes and enough open ground for movement and combat.
- Separate construction timber from firewood. Add trees as harvestable renewable resources with deterministic regrowth; cut, regrow, and seasonal production must persist in saves.
- Turn residential parks into explicit farm sites. Conversion costs materials and labor, removes public green space, produces food by season, and can be contested or damaged.
- Expand weather beyond the current deterministic storm event: add seasonal ground changes, wind, and wet surfaces only after their simulation effects are defined. Keep weather visuals outside collision and route rules.

### B2. Authored city expansion

- Preserve the 5x5 Ash Market district as the dense Barcelona-inspired core and compatibility fixture.
- Add a connected authored layout that transitions through mixed-use and residential neighborhoods to lower-density suburbs, parks, wooded edges, and open fields. Vary street spacing, lot size, building footprint, and block silhouette by neighborhood.
- Add recognizable, useful destinations such as schools, apartment courtyards, small clinics, corner shops, supermarkets, garages, transit stops, civic buildings, and suburban homes. Give each district readable loot, housing, farming, defense, and infection trade-offs.
- Put authoritative terrain, building footprints, entrances, occupancy, and stable block IDs in the portable simulation/world descriptor. Godot renders those contracts and must not add scene-only collision or occupancy rules.
- Keep world expansion and save migration together. Define small deterministic fixture maps, movement/route acceptance, and migration from existing saves before replacing the current map dimensions.
- See [the authored city plan](docs/authored-city-plan.md) for layout principles and staged acceptance criteria.

### C. Personal survivor campaign and moving headquarters

- Add an active-survivor identity and possession command. The current player character moves directly; followers use companion tactics, formations, retreat, healing, and role-aware equipment.
- Replace the five-person Road Crew as a separate control mode with a small field party. Keep roster and settlement management available from mobile-friendly panels.
- Derive population capacity from defended territory, beds, food production, and community level. State the blocker before recruiting or settling.
- Allow a prepared community to relocate its headquarters to a controlled, supplied block. Require transport, food, fuel, and construction workers; transfer residents and stockpiles over time. Leave the old site physically present and vulnerable rather than deleting it.
- Test possession changes during combat, companion recovery, recruitment at capacity, interrupted relocation, attack during migration, and save/load at each stage.

### D. Living factions and long campaign

- Give each faction goals for food security, medicine, territory, recruitment, training, defense, alliance, and recovery. Balance a shared decision loop so no faction stalls forever or expands suicidally.
- Add faction memory and survivor relationships, diplomacy, trade routes, leadership, and territory transfer. Show reasons for threats, bargains, departures, and defections.
- Add a campaign chronicle for rescues, deaths, outbreaks, discoveries, base moves, treaties, raids, and block changes.
- Replace fixed zombie clusters with local infection pressure, noise response, migration, and recoverable areas. A block with five infected is currently marked red and cannot be settled; autonomous horde consolidation, block occupation, contested territory, and stronghold assaults are designed in [the infestation plan](docs/zombie-infestation-plan.md), but are not implemented yet. Avoid timed wave spawns.
- Verify faction and horde progression under multiple seeds, no-player-intervention simulations, and long save/replay runs.

### E. Visual and interaction redesign

- Replace the current primitive architectural pass with an original low-poly asset language: modular buildings, trees, grass, park pieces, cars, walls, gates, weather, and distinct survivor clothing/body types.
- Make one survivor visually readable at normal zoom. Use color, pose, and icon markers for health, role, danger, and selected follower commands.
- Keep a full-screen world view, compact status strip, large touch actions, and contextual panels. Audit safe areas, text scale, controller focus, screen rotation, and desktop layouts.
- Profile Android before adding vegetation density, shadows, animation, gore, or weather effects. Provide a lower-cost visual profile without changing simulation outcomes.

### E2. Morale, comfort, and settlement power

- Place books, playing cards, music CDs, batteries, and reusable handheld games in believable loot locations. Let their modest comfort effects ease morale and fatigue without replacing food, rest, treatment, or social contact.
- Let survivors choose low-cost leisure activities during free time; account for morale, fatigue, safety, and battery availability. Keep activity outcomes deterministic and visible in the survivor sheet.
- Extend the current generator, solar, and water tank utilities with repair, fuel, storage, noise, and weather trade-offs. Keep them as scavenged infrastructure installed at the base, not free resource buttons.
- Keep any optional retro-game activity isolated behind an adapter and content licensing plan. Do not bundle ROMs; first measure Android storage, memory, input, suspend/resume, and battery costs.

### F. Stable campaign and distribution

- Version saves for map geometry, seasons, tree regrowth, farms, survivor possession, relocation, and faction state. Migrate old saves safely or explain why a save needs the matching build; never silently discard a campaign.
- Keep three local save slots, recovery copies, and offline launch. Verify pause/resume, Android process death, storage exhaustion, and backup restore.
- Establish the supported Android/PC matrix, device performance budgets, controller/touch accessibility, privacy text, age rating, licensing credits, crash reporting policy, and release signing.
- Package the offline campaign as a one-time purchase target. Validate Play Console account, billing, tax, refund, and testing requirements from current official guidance before release.

### G. Optional online city campaign

- Define guest-first identity and account linking outside `z-core`. Evaluate Google Play Games sign-in alongside Supabase/Firebase only after a local campaign is stable.
- Run invite-only sessions with server-authoritative commands, deterministic replay, reconnect, duplicate-command protection, and durable checkpoints.
- Add city-region shards, moderation/reporting, abuse handling, account deletion/export, map-data licensing review, backups, and measured hosting costs before public matchmaking.
- Keep offline play fully usable if a player declines login, loses service, or the online backend closes.

### H. Optional location-based AR

- Keep AR independent from the standard offline campaign. Use an authored scenario area and the same deterministic simulation, with a Godot Android adapter translating camera pose into local movement and aim commands.
- Start with a camera/pose prototype and safe manual calibration. Treat Geospatial VPS anchors as optional and device-checked; preserve a normal map-view fallback when tracking, location, or network is unavailable.
- Do not store or upload camera frames or GPS trails. Request camera access only when AR starts; real-world map generation is not part of the campaign.
- Test placement, drift, heat, battery, accessibility, and physical safety before adding combat. See [AR mode plan](docs/ar-mode-plan.md).

## Technical constraints

- `src/z-core` owns fixed-tick simulation, deterministic season/resource rules, pathfinding, faction decisions, and save serialization. No engine objects, wall time, network, or storage calls in the core.
- `src/z-godot` translates commands and snapshots. `z-project` owns rendering, camera, input, audio, and UI.
- Authored map descriptors stay versioned and deterministic. Keep any future external map-data experiment separate from campaign world generation and never use raw GPS inside the simulation.
- Expand dimensions through shared contracts and synthetic fixtures. Remove hardcoded `5`, `25`, and fixed block arrays only with bounds, navigation, save, minimap, rendering, and export tests in the same integration.
- Keep each feature branch to one deliverable. Land shared simulation/save/map contracts before dependent UI or content branches.

See [the game brief](Z-Day.md), [milestones](MILESTONE.md), [authored city plan](docs/authored-city-plan.md), [world/save/online plan](docs/world-save-online-plan.md), and [online identity plan](docs/online-auth-backend-plan.md).
