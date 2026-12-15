# Z-Day development milestones

[Game brief](Z-Day.md) · [Implementation roadmap](ROADMAP.md) · [Contributor rules](AGENTS.md)

## Product and release scope

Z-Day is a one-time paid, offline-first zombie-survival campaign. The player controls one survivor in the field while companions, settlements, and rival groups operate autonomously. Barcelona-inspired Ash Market remains the default scenario. The unreliable location-based map generator has been retired; campaign maps will be authored, deterministic, and playable offline. Login is optional and reserved for future online identity.

The current 0.8 prototype keeps a 5x5-block RTS-style district inside a larger 176x156 world. It is not yet the single-survivor campaign described here. Terrain interaction, player-control model, seasons, separate firewood, park farms, relocation, online play, and Play Store distribution are gated by the milestones below. Save version 7 adds installed home utilities and migrates version 6 and earlier saves.

| Release | Scope | Acceptance |
| --- | --- | --- |
| Survival foundation | Essential settlement staffing, seasonal food/heating, competent rival growth, carpenter-gated defenses | Seeded core tests cover staffing, seasons, faction expansion/recruitment, wall requirements, resource shortages, and save/replay consistency |
| Campaign vertical slice | One active survivor, autonomous field party, rescue/recruitment, 7x7 urban-to-wilderness map, one movable headquarters, park farms, renewable woodland | New player completes a 15–25 minute run with a base move, seasonal transition, faction interaction, save/resume, and a clear win or loss |
| Paid Android/PC campaign | Tutorial, polished low-poly art, three local save slots, accessibility/settings, bundled districts and signed Android release | Offline install and campaign completion on reference Android and PC devices; performance, privacy, crash recovery, and storefront metadata reviewed |
| Optional online prototype | Guest-first account linking, invite-only server-authoritative city-shard co-op | Reconnect, replay agreement, duplicate-command protection, account deletion, moderation, licensing, backup/restore, and sustainable operating-cost gates pass |
| Wider platforms | Controller-first PC polish, then evaluate console and other exports | Every target has a named device/SDK matrix and passes the same campaign acceptance fixture |

Do not publish a release date or claim online/console support before its acceptance gate passes. Platform APIs, storefront rules, signing, and billing requirements must be checked against current official guidance during release preparation.

## 0. Simulation and repository foundation

- [x] Keep `src/z-core` portable C++17 with fixed ticks and seeded simulation.
- [x] Keep Godot presentation and input in `z-project`; translate state through `src/z-godot`.
- [x] Bundle Barcelona-inspired Ash Market as a playable offline default and retain synthetic fixtures.
- [x] Add local three-slot saves with checksums and recovery copies. Explicit save migrations remain required for future persisted world changes.
- [x] Add independent PC, touch, and gamepad control help for the current RTS prototype.
- [ ] Establish deterministic command logs and canonical state hashes before online multiplayer.
- [ ] Keep main for approved snapshots. Integrate one feature at a time from current dev; never mix credentials, generated exports, or imported map caches into source control.

## 1. Survival essentials — current phase

- [x] Provide food, medicine, timber, tools/gear, scavenging, treatment, combat, and settlement jobs in the prototype.
- [x] Keep C3 as a residential home block and place specialty loot stores in commercial districts; verify block-zone and building-loot classifications.
- [x] Make kitchen and clinic staffing precede optional jobs when safe workers are available; choose role fit and use deterministic tie-breaks.
- [x] Let rival factions recruit, gain skill through work, and pursue expansion from controlled frontiers.
- [x] Make factions attempt an affordable safe expansion before spending on extra fortification.
- [x] Require a Workshop survivor with Carpentry 2+ for player strong-perimeter upgrades; report the unmet requirement in the UI.
- [x] Add a deterministic 40-day seasonal cycle: ten days per season, seasonal garden growth/yield, winter wood heating, and morale/fatigue costs when fuel is short.
- [x] Add direct tap/right-click infected attack orders, strength-aware autonomous engagement, horde-scaled infected damage, slower infected movement, and rare seeded cross-map horde marches.
- [x] Restrict survivor gender labels to Male/Female; add two discoverable dog companions that follow crew, speed up nearby scavenging, help fight infected, lift nearby morale, and protect the home garden.
- [ ] Add tests for absent specialists, blocked jobs, assigning a worker away from an essential role, faction recruitment after expansion, carpenter loss, winter stockpile exhaustion, and repeated save/replay.
- **Exit:** An unattended but viable settlement keeps food and care staffed; rivals can grow; walls and seasons create legible resource choices.

## 2. Larger world and renewable ecology

- [ ] Replace fixed 5x5 dimensions with a versioned world descriptor and stable block IDs. Keep a small 5x5 test fixture.
- [x] Expand the bundled world to 176x156 cells around the preserved 5x5 core, add deterministic grass, woodland, and rocky clearings, and migrate legacy unit and path coordinates in save version 5.
- [x] Remove randomized rooftop clutter and use selected 3–4-storey buildings as elevated road-crew lookout and firearm outposts.
- [ ] Unify wilderness visuals with simulation terrain collision, renewable wood harvesting, and terrain-aware resource nodes. Validate route bounds and performance.
- [ ] Add explicit terrain and park data to the versioned world descriptor and simulation snapshots. Buildings, walls, vegetation, and units must use the same navigation/collision contract.
- [ ] Separate construction timber from firewood. Add harvestable tree stands with deterministic regrowth, seasonal behavior, and save persistence.
- [ ] Make residential parks convertible into farm plots with labor/material cost, seasonal yield, green-space trade-offs, and damage/contest rules.
- [ ] Add low-cost grass, woodland, park, and season visuals; keep density profiles presentation-only.
- **Exit:** A seeded campaign traverses the city-to-wildland map, regrows its renewable resources, converts a park, and survives a seasonal cycle after save/load.

## 2b. Authored urban and suburban map

- [ ] Keep Ash Market as the dense urban starting district and compatibility fixture.
- [ ] Add mixed-use neighborhoods and lower-density residential suburbs with distinct street spacing, lot footprints, yards, and building silhouettes.
- [ ] Add authored parks, schools, corner stores, supermarkets, garages, civic buildings, clinics, transit stops, and suburban homes with useful simulation roles.
- [ ] Put terrain, occupancy, entrances, movement, zones, and stable IDs in the versioned `z-core` world contract; have Godot present those shared facts.
- [ ] Make all neighborhoods directly reachable and legible at map and close camera scales; keep the opening route and home block playable.
- [ ] Add deterministic small-map fixtures, route/collision checks, and explicit save migration before expanding the production map.
- **Exit:** A player can travel continuously from dense Barcelona-style streets through varied residential districts to a suburban/wooded edge, with neighborhood layouts changing gameplay resources and risk.

## 3. Personal survivor campaign and territory-led growth

- [ ] Replace multi-select direct movement as the primary play loop with one active survivor. Define possession/switching rules and prevent unsafe switches from skipping combat consequences.
- [ ] Build a small autonomous companion party with follow, defend, heal, retreat, formation, and role-aware equipment behavior.
- [ ] Replace the fixed Road Crew mode with field-party membership, recovery, deployment, and return orders.
- [ ] Set population capacity from defended controlled territory, housing, food, and settlement upgrades. Explain limits and costs before recruitment.
- [ ] Relocate the headquarters to a prepared owned block. Move people and stockpiles over time, consume transport/fuel/materials, permit interruption, and leave the old site vulnerable and persistent.
- [ ] Keep direct roster access for management and emergencies without returning to full-roster RTS control.
- **Exit:** One survivor can explore with companions, return to a growing community, recruit only within clear capacity, and move the headquarters without losing survivors or save state.

## 4. Factions and long-campaign behavior

- [ ] Give each rival faction readable priorities for food, medicine, training, territory, defense, recruitment, migration, and alliances.
- [ ] Simulate faction growth away from the player with deterministic bounded updates. Prevent resource deadlocks, suicidal expansion, and indefinite idle factions.
- [ ] Add trade, treaty, alliance, war, defections, leadership, and faction memory in dependency order.
- [ ] Add a campaign chronicle for rescues, deaths, outbreaks, discoveries, captures, relocations, treaties, and raids.
- [ ] Model infection pressure and horde migration through local noise, population, weather, and clearing; do not respawn fixed attack waves. Five infected currently mark a red, uncleared block; autonomous stronghold formation, migration responses to noise/weather, and contested zombie occupation remain future work per [the infestation plan](docs/zombie-infestation-plan.md).
- **Exit:** Seeded long runs show varied, explainable faction and outbreak outcomes without player intervention.

## 5. Art, interface, and platform quality

- [x] Replace raised block-by-block pavement plinths with connected low-profile streets; reduce repeated street clutter and add clearer home, storefront, warehouse, and courtyard cues.
- [x] Rework the campaign HUD into an icon-led status and resource bar, larger tap targets, and survivor cards with live health, fatigue, and morale.
- [x] Move input scheme selection into a dedicated Options panel; add saved music/effects volume controls, distinct menu/gameplay scores, and a 1×–10× time selector defaulting to 1×.
- [x] Run simulation time at its declared 20 ticks per second at 1×; let the player select 1×–10× without making normal movement depend on render frame rate.
- [x] Add a detailed survivor dossier that opens on single selection, keeps the survivor left of the remaining viewport, follows them, and recenters when dismissed or the player gives another order.
- [x] Switch single-character focus to a close perspective follow camera and restore the prior overhead orthographic zoom when focus clears.
- [x] Add a saved perspective/orthographic view toggle with zoom-dependent overhead pitch and touch, mouse/keyboard, and controller-trigger zoom controls.
- [x] Award persistent, skill-specific XP for relevant jobs and actions; show progress to the next skill rank on each survivor dossier.
- [x] Add common melee scavenging (knife, machete, baseball bat) and reserve firearms for specialist loot caches.
- [x] Add deterministic morale loot: books, cards, CDs, and battery-powered reusable handheld games with small morale/fatigue effects and location-specific caches.
- [x] Add the illustrated eight-panel Ash Market opening with in-balloon dialogue, Barcelona location labels, full-screen camera pans, skip, first-run playback, and title-screen replay.
- [x] Put Box Select on the persistent main HUD and clarify selection, movement, and scavenging hints.
- [x] Refresh the title menu, HUD controls, dialogs, and field panels with one flat, high-contrast charcoal/blue visual system; keep campaign actions and icon-led navigation connected.
- [x] Establish the initial low-poly character style with simpler survivor and dog silhouettes, ambient fill, and filmic lighting.
- [x] Add a pulsing shader ring for selected survivors, scheduled rainstorms with lightning, and a house-yard home scene with a rear treeline.
- [x] Add rare generator, solar panel, and water tank salvage. Delivery installs visible home props; generators improve clinic healing, panels reduce winter fuel, and tanks gather water with a storm bonus.
- [ ] Extend the low-poly art pass to buildings, vehicles, trees, parks, tools, weapons, walls, gates, weather, and seasonal ground cover.
- [ ] Give survivors distinct body shapes, clothing, colors, and readable specialist markers; support a reduced-effects profile for lower-end phones.
- [ ] Preserve a full-screen world view with compact status, accessible touch targets, contextual detail panels, PC keyboard/mouse support, and controller navigation.
- [ ] Audit landscape/portrait transitions, safe areas, text scaling, contrast, keyboard focus, pause/resume, and screen readers where feasible.
- [ ] Profile CPU, memory, draw calls, load time, storage, and battery on reference Android and PC hardware before adding expensive effects.
- [ ] Complete an original art/audio provenance and license list.
- **Exit:** A new player can learn and finish the vertical slice on Android and PC with readable characters and controls at the supported resolutions.

## 6. Save safety and paid release

- [ ] Add explicit migrations for world dimensions, terrain, seasons, tree regrowth, farms, active survivor, population capacity, and headquarters relocation.
- [ ] Test app termination during save, storage full, corrupt/recovery files, Android process death, and device change.
- [ ] Keep three local save slots and offline campaign access independent from accounts and online services.
- [ ] Set Android/PC minimum specs, accessibility settings, age rating, privacy text, crash-reporting policy, support contact, and release signing.
- [ ] Verify current Play Console testing, paid-app billing, content-rating, data-safety, account-deletion, and tax steps against official documentation before listing.
- [ ] Validate a signed Play Store bundle and a directly installable test APK on physical hardware.
- **Exit:** The paid offline campaign installs, saves, resumes, and completes on reference devices without login or network access.

## 7. Optional online city campaigns

- [ ] Define guest identity and account-linking adapters outside `z-core`. Compare Google Play Games sign-in with Firebase/Supabase after a working offline campaign.
- [ ] Add invite-only co-op using an authoritative C++ simulation server and validated tick-stamped commands.
- [ ] Add shard membership, reconnect, duplicate-command handling, server checkpoints, durable event logs, and deterministic replay checks.
- [ ] Add player reporting, moderation operations, abuse controls, rate limits, account export/deletion, backup/restore drills, and cost monitoring.
- [ ] Version and validate authored world bundles before sharing them between players or hosting them.
- **Exit:** A small private city shard remains recoverable and affordable under load; offline campaigns remain unaffected by account or service failure.

## 8. Optional location-based AR

- [ ] Prototype camera and pose tracking on supported Android devices behind a platform adapter; keep the standard campaign playable without camera or fine-location permission.
- [ ] Use an authored test district and local simulation commands; add safe manual calibration and a map-view fallback when tracking or network support is missing.
- [ ] Test world-anchor drift, battery, heat, accessibility, privacy, and physical safety before enabling walking combat. See [AR mode plan](docs/ar-mode-plan.md).
- **Exit:** A player can explore a safe outdoor area with a stable virtual encounter, and return to the same offline campaign without data loss.
