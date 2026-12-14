# Z-Day development milestones

[Game brief](Z-Day.md)

## Product and release scope

Z-Day starts as an offline zombie survival strategy game. Barcelona-inspired Ash Market is the default, bundled scenario; players can optionally generate and cache a local city. Start with a small, seeded group of survivors, establish a settlement, rescue and recruit people, and reclaim districts from growing zombie pressure. Assigning survivors to defense leaves fewer people available for construction, scavenging, and recovery. Reclaiming territory opens new resources and increases the perimeter to defend.

The player commands individuals and groups from a 3D overhead view. Seeded zombie hordes and survivor groups begin in different territories and fight for control of connected districts. A run begins with an exposed settlement, builds through scavenging and encounters triggered by sight, and ends in district reclamation or settlement collapse. Use original artwork, interface, maps, rules, and fiction.

| Release | Proposed scope | Completion |
| --- | --- | --- |
| Vertical slice | Barcelona-inspired default district built from a bundled map chunk, with authored settlement, recruitment, attack/counterattack, and three local save slots | Finish a 15–25 minute scenario with a win, a loss, and reliable save/resume |
| Godot 1.0 | Offline campaign with a tutorial and three bundled districts, seeded territory and groups, adjustable difficulty, exactly three local save slots, optional generated/cached city maps | Stable PC, Android, and browser packages on the declared support matrix |
| Proteus stable ports | Same campaign objectives and simulation rules, with target-specific presentation and measured capacity limits | Independent stable package for each of Wii, Wii U, PS3, PS4, original Xbox, Xbox 360, and Xbox One |
| Location-aware prototype | On Android, let the player opt into one-time nearby map data and build a playable city chunk; keep Barcelona as the default and all generated chunks available offline after caching | User-initiated foreground permission, bounded area selection, OSM attribution, deterministic offline replay, safe navigation, and device performance validated |
| Post-1.0 online prototype | Invite-only authoritative co-op in one city shard, then a small persistent shared-city pilot with global recovery events | Reconnect, recovery, moderation, licensing, privacy, and operating-cost gates passed before expanding shard count or player population |

Campaign size, camera style, timing, release order, and performance goals are planning defaults. Confirm them during preproduction and revise them using playtests and hardware measurements. Ports start during foundation work and can release independently after passing their gates. Desktop starts with Windows x64 and Linux x64. Decide macOS support based on hardware access and packaging capacity before alpha.

## Technical direction

| Planned location | Responsibility |
| --- | --- |
| `src/z-core/` | Portable C++ simulation, rules, navigation, scenario objectives, seeded generation, save codecs |
| `src/z-core/tests/` and a future headless runner | Command runner, replays, simulation tests, profiling, and content validation |
| `src/z-godot/` and `z-project/` | Godot project, C++ GDExtension bridge, camera, controls, rendering, UI, audio, and platform lifecycle |
| `frontends/proteus/` | Proteus game client and platform integration for console rendering, controls, UI, audio, storage, and lifecycle |
| `content/` and `tools/` | Authoring sources, converters, validation, and target-specific asset cooking |
| `tests/fixtures/` | Golden command logs, map and save fixtures, and performance scenarios |

- Build the same core source into a static library or SDK-native object set per target. Use CMake/CTest for host development and preserve SDK-native build entry points where required. Use an explicit shared source manifest when build systems differ.
- Start with a C++17 candidate and confirm its compiler, linker, and standard-library subset on every SDK before locking the baseline. Compile and run allocator/container probes. Keep filesystem, threading, networking, wall-clock time, exceptions, and RTTI out of the core's required runtime surface.
- Drive the core with fixed ticks, starting at 20 Hz. Clients submit tick-stamped commands with stable IDs and consume read-only snapshots and events. Hosts own timing, input, rendering, sound, and persistent storage. GDScript may handle presentation glue. Godot physics and navigation may support visuals and picking.
- Specify deterministic rules for RNG, iteration order, pathfinding ties, and arithmetic. Use explicit-width integer or fixed-point quantities where arithmetic affects outcomes. Canonicalize byte order and schema versions for saves, scenario assets, and replay records. Compare state hashes across supported builds using the same content, simulation profile, seed, and commands.
- Normalize open geodata offline to local metric coordinates and stable road, building, and block IDs. Package compact district chunks. At runtime, use shared C++ to generate district topology, footprints, seeded territory, and navigation from the chunks. Godot and Proteus build render geometry from those outputs. Bake reusable art and audio into target packs. Keep campaign data and rules shared. If a low-memory profile changes simulation-affecting limits, record its ID in saves and replays and verify every campaign objective under that profile.
- For the Android location-aware prototype, isolate foreground location and network access in the Godot client. Convert a bounded, cached geodata extract into the same versioned local-metric chunk format used by bundled maps. The deterministic simulation receives the chunk and a seed, never raw GPS or network responses.
- Keep scenario data separate from world-state saves. Three user-visible save slots reference content-addressed city chunks in a separate local cache. Missing or corrupt map data must be reported rather than silently substituting another city.
- Keep the Godot and Proteus clients thin. Reuse Proteus engine facilities after inspecting the actual API and supported backends. Keep game-specific policies in Z-Day and general platform fixes in Proteus.

## Target matrix

The SDKs below are candidates until an actual Proteus or Godot build runs on the target. Pin versions and the required host environment after the smoke tests.

| Target | Client and toolchain path | First platform proof |
| --- | --- | --- |
| Windows and Linux PC | Godot 4, matching export templates and `godot-cpp`, native GDExtension libraries | Packaged editor-free launch, input, and save/restore on both operating systems |
| Android | Godot Android export, pinned Android SDK/NDK, arm64-v8a first | Install APK and run the native extension on physical hardware. Exercise touch, pause/resume, and interrupted writes. Produce signed AAB if shipping through Play |
| Web | Godot Compatibility renderer, Emscripten-built WASM extension with matching templates and Extension Support enabled | Run hosted export with its actual deployment headers. Test first-interaction audio, focus, persistence, and cold load across the declared browsers |
| Wii | Proteus, devkitPro devkitPPC + libogc | Launch DOL. Exercise Wii Remote or supported pad, low-resolution UI, asset loading, and save to supported storage. [devkitPro Wii rules](https://github.com/devkitPro/devkitppc-rules/blob/master/wii_rules) |
| Wii U | Proteus, devkitPPC + WUT | Launch RPX using the chosen runtime. Verify TV/GamePad behavior, input, audio, and saves. [WUT](https://github.com/devkitPro/wut) |
| PS3 | Proteus, PSL1GHT toolchain | Run the core on the PPU. Exercise controller, renderer, audio, and storage on hardware. [PSL1GHT](https://github.com/ps3dev/PSL1GHT) |
| PS4 | Proteus, OpenOrbis candidate | Launch a packaged build on the declared homebrew environment. Exercise controller, renderer, audio, and storage. [OpenOrbis](https://github.com/OpenOrbis/OpenOrbis-PS4-Toolchain) |
| Original Xbox | Proteus, XboxDev nxdk candidate | Boot XBE and measure available memory with a representative asset pack and pad navigation. [nxdk](https://github.com/XboxDev/nxdk) |
| Xbox 360 | Proteus, Free60 libxenon candidate | Prove C++ runtime compatibility and run the shared scene on hardware, including usable graphics, input, audio, and save backends. [libxenon](https://github.com/Free60Project/libxenon) |
| Xbox One | Proteus hosted in a C++ UWP app under Xbox Developer Mode as the initial candidate | Deploy an app package on Xbox One and measure graphics, controller, app storage, suspend/resume, and runtime resource limits. [Microsoft Xbox UWP FAQ](https://learn.microsoft.com/en-us/previous-versions/windows/uwp/xbox-apps/frequently-asked-questions) |

For Web, validate whether the pinned extension and template work together in the intended threading mode. Prefer the simplest configuration the proof supports. Prove cross-origin isolation on the intended host for the Web extension export. If extension loading or hosting is a blocker, build a custom Godot Web export template with a static C++ engine module around the same core and repeat the deployment tests. Provide browser save import/export if persistence is unavailable or unreliable. [Godot Web export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)

## 0. Preproduction and toolchain proof

- [ ] Write the one-page scenario specification with the starting roster, initial resources, day/night schedule, territory rules, and win/loss conditions.
- [ ] Prototype the 3D camera, ground picking, survivor selection, settlement menu, and readable HUD for mouse, touch, and controller. Use a flat test board while the map pipeline is built.
- [ ] Identify the Proteus repository, revision, build instructions, available SDKs, reusable APIs, test hardware, and owner for each target. Record gaps in rendering, input, sound, storage, and packaging.
- [ ] Pin Godot, `godot-cpp`, desktop compilers, Android SDK/NDK, Emscripten, and viable console SDK revisions. Document install locations and reproducible host or runner setup.
- [ ] Set up the source layout and build matrix. Compile a seeded core tick, issue an input command, display a moving marker, play a sound, and round-trip a save through each candidate target. Use PC, Android, hosted Web, Wii, and original Xbox as the first proofs. Run remaining target proofs in parallel with core work as hardware becomes available.
- [ ] Compare initial state hashes and confirm 32-bit, 64-bit, little-endian and big-endian behavior on applicable targets. Measure startup, memory, and frame cost. Record any backend blockers with a specific follow-up milestone.
- [ ] **Exit.** Godot PC, Android, and hosted Web plus one constrained Proteus target run the same sample. Every other target has a successful proof or a recorded blocker, owner, and next test.

## 1. Playable graybox

- [x] Build the synthetic city block and verify obstacle-aware movement in C++ and Godot.
- [x] Connect 25 Ash Market blocks, add a six-person starting crew, and validate all 4,800 street cells and 175 roofs.
- [x] Deliver supplies and recruit nearby survivors. Resolve district clearance or crew loss.
- [x] Support shared rooms, doorway sight, pursuit to last sighting, contact damage, fatigue, recovery and conversion with skill loss.
- [x] Select and move individuals or groups by tap, roster and drag box. Track named survivors, gender, skills, cargo, distance and deliveries.
- [x] Exercise pause, delivery, cross-block orders, recruitment and restart through Godot. Verify both endings in core tests.
- [x] Package an ARM64 debug APK and verify its archive and signature.
- [x] Add a boot-art main menu with controls, independent music/effect toggles, and a looping ambient score with procedural UI, pickup, injury, recruitment, and ending cues.
- [x] Search each container once, collect weapon tiers, deliver materials, assign five home jobs and grow rooftop food across three settlement levels.
- [x] Test interrupted searches, contested loot, empty stockpiles, missed meals, growth pauses and upgrade costs.
- [x] Pan and zoom across the full district. Keep orders and group selection across block boundaries.
- [x] Give each person a six-slot inventory and separate armor and weapon tiers. Test consumption, search contention and full packs.
- [x] Assign jobs by skill with scheduled breaks, morale and explicit Road Crew orders.
- [x] Prioritize automatic staffing by each survivor's strongest job skill, show the best-fit role during manual assignment, and keep right-edge HUD controls and full-screen panels inside mobile safe margins.
- [x] Allow two survivors per home job and scale garden, workshop, clinic, and kitchen output with staffing.
- [x] Automate block-by-block Road Crew sweeps across buildings and roadside supplies, with return trips to unload and recover.
- [x] Simulate wandering infected and four neighboring factions with shared loot, construction, hostility, truces and food aid.
- [x] Start each rival faction with five survivors and recruit unaligned residents as controlled territory grows.
- [x] Add individual aimed-fire orders for armed survivors with finite ammunition, skill-scaled damage/cadence, and ammo caching/reloading.
- [x] Add procedural muzzle flashes, bullet tracers, hit sprays, persistent capped blood pools, and visible grounded corpses.
- [x] Add seven buildings per block, survivor experience and levels, tower fire, infected corpse salvage, and first-pass faction territory expansion.
- [x] Gate settlement with five survivors and ten each of food and wood. Award block-specific food, lumber, or defense bonuses.
- [x] Color-code player, rival, frontier, and unclaimed territory on the minimap. Make rivals' blocks require clearing before capture.
- [x] Add autonomous looting and safe-building behavior for independent survivors, plus scavenged-timber barricades that improve defense and appear in the world.
- [x] Distinguish residential, commercial, and industrial blocks with zone-specific container loot, local recovery/resource yields, street details, and minimap markers. Mark four dense infected blocks as red strongholds.
- [x] Build visible perimeter walls, gates, and outposts; fortify owned blocks for damage reduction; link neighboring fortified blocks to the home resource network.
- [x] Bind settlement commands through the Godot bridge. Let players inspect a block by name, attempt an expansion, and see the exact missing requirement or clear-block warning.
- [x] Replace the save screen's broad visibility toggle with modal state restoration, a visible close/back control, Escape handling, and disabled resume/delete actions for empty slots.
- [x] Use translucent world HUD panels, compact survivor status, detailed inspect menus, specialist badges, and rare medical/repair manuals that improve skills.
- [x] Add recognizable grocery, gas, police, hospital, and hardware points of interest with matching salvage profiles, popup labels/icons, and distinct rooftop/facade graphics.
- [x] Name and color-code those points of interest above their rooftops when zoomed into a block; cover their map labels with a UI regression script.
- [ ] Test launch, touch hit areas, audio, focus changes and a full patrol on a physical Android device.
- [ ] Validate the shared district format against the synthetic fixture before importing Cincinnati.
- [ ] Verify tower combat, salvage, progression, and faction expansion in deterministic scenarios and on Android.
- [ ] Finish diplomacy, alliance merges, and visible faction intent. Factions now have tracked populations, territory, supplies, base levels, and individual progression; hostile groups raid and capture rival blocks after defenders fall.

- [ ] Implement fixed ticks, seeded RNG, commands and event output, stable entity IDs, tile occupancy and navigation, and a headless scenario runner.
- [ ] Model survivors, settlement stockpiles, build slots, district boundaries, and objectives. Add food and materials, job assignment, supply collection, barricade construction, combat, and basic zombie behavior.
- [ ] Complete a loop in which the player scouts, recruits, scavenges, builds, survives an encounter, and reclaims one block. Handle unreachable targets, blocked construction, deaths, depleted resources, and failed objectives.
- [x] Add distinct Godot touch, PC mouse/keyboard, and gamepad control schemes with separate icon-led help pages. Proteus input integration and device verification remain separate work.
- [x] Add three local save slots with metadata, integrity checks, a previous valid copy, and a reference to separately cached map chunks. The initial binary schema requires a compatible game build; migrations, command logs, interrupted-write verification, and device lifecycle checks remain open.
- [ ] **Exit.** Play from a fresh start to victory and defeat in Godot. Replay fixture commands in headless native and WASM builds plus the initial Proteus target and compare canonical state hashes.

## 2. Vertical slice

- [ ] Normalize one bundled open-data extract offline. Generate road surfaces, building meshes, block boundaries, and shared navigation at runtime. Derive fallback heights when the source has incomplete height data. Preserve source attribution and use authored overlays for tutorial and encounter placement.
- [ ] Seed horde zones and survivor territories from navigable blocks. Validate connected routes, fair starting separation, and reproducible placement. Implement contested control, reinforcements, retreat, and ownership changes in the portable simulation. Verify that AI groups can take or lose territory without player interaction.
- [ ] Add group selection, rally points, context actions, camera navigation, pause and speed controls as appropriate, resource feedback, an objective log, and clear reasons for failed commands.
- [ ] Finish representative art and audio with clear unit silhouettes, readable controller focus, touch-safe targets, adjustable UI scale, and a screen-safe layout.
- [ ] Establish the map editor/import workflow, shared schemas, and per-target cooker. Validate reachability, asset references, spawn points, and pack size before producing builds.
- [ ] Add spatial indexing, bounded pathfinding work, and horde update budgets as profiling requires. Start with presentation reductions such as texture size, particles, audio voices, and view distance. Confirm any simulation limits through campaign validation.
- [ ] Run the slice on PC, Android, Web, and a constrained Proteus target. Use a siege fixture to record P95 frame and tick times, peak memory, and load time across reference devices. Aim for 60 fps on desktop and 30 fps on lower-tier hardware, with simulation work comfortably inside the fixed tick budget. Freeze target-specific thresholds and fixture counts from measurements before alpha.
- [ ] **Exit.** A new player can complete the slice using each input scheme. End-of-scenario pressure stays within the agreed budgets and the Proteus build uses the shared scenario data.

## 3. Alpha and feature complete

- [ ] Implement the full campaign loop across three districts, including persistent survivors and settlement progression, seeded roster variety, unavailable or injured survivors, resource scarcity, defense escalation, and campaign ending.
- [ ] Produce three bundled district datasets with original objectives, encounters, artwork, music, sound, and tutorial prompts. Track asset provenance, licenses, and credits from ingestion to package.
- [ ] Add settings, control bindings where supported, audio sliders, readable contrast and scalable text, difficulty, pause behavior, loading and failure screens, save slots, and replay export for reproducing bugs.
- [ ] Lock supported OS/device/browser combinations, memory and pack-size budgets, and save guarantees. Validate any save migration that was promised to testers.
- [ ] Finish a playable campaign build on each feasible Proteus backend. Add missing adapters against Proteus and verify the weakest target can complete the same objectives. Put remaining blockers into the corresponding target's release backlog.
- [ ] Add CI for host builds, warnings, sanitizers, content validation, replay fixtures, Godot export builds, and cross-compiles where SDK access permits. Use manual hardware reports for the remaining checks.
- [ ] **Exit.** All intended 1.0 systems and campaign objectives are present. Freeze feature additions and triage work by crashes, save integrity, stalled progression, usability, and performance.

## 4. Beta and release candidate

- [ ] Run blind playtests across input schemes. Balance early recruitment, settlement upkeep, defense scaling, recovery after losses, and territory incentives.
- [ ] Run campaign playthroughs, stress sessions, and save migration/corruption tests. Cover low storage, controller reconnect, resolution changes, Android suspend/termination, browser reload and tab throttling, and console storage removal during saves where applicable.
- [ ] Recheck the siege fixture against per-target budgets, plus late-campaign memory and long-session stability. Compare replay artifacts on representative architecture families.
- [ ] Rebuild from a clean checkout and produce versioned export artifacts, symbols, build manifests, checksums, installation notes, release notes, credits, and third-party notices. Keep signing credentials outside the repository and verify release signing where required.
- [ ] Test downloadable PC archives or installers, clean Android install and update, and production Web hosting with compression, cache invalidation, and upgrade/reload behavior. Verify each Proteus package on the intended hardware launch and storage setup.
- [ ] **Exit.** A clean install and supported upgrade pass on each target being released. No open crash, data-loss, or campaign-blocking defects. Document known lower-severity issues and the rollback procedure.

## 5. Stable releases and maintenance

- [ ] Tag the tested Godot 1.0 build, publish PC, Android, and Web artifacts to the selected channels, and verify downloads and production Web startup from a clean client. Archive symbols and the reproducible build manifest.
- [ ] For Wii, Wii U, PS3, PS4, original Xbox, Xbox 360, and Xbox One, record individual statuses for SDK proof, campaign complete, beta, and stable. Each stable port needs a real-hardware playthrough covering input, saves, the heaviest scenario, fresh install/update, and final package launch. Keep release prerequisites visible for any target still in progress.
- [ ] Publish each verified Proteus build with supported hardware/runtime, controls, storage requirements, package format, and known limitations. Treat Xbox One Developer Mode distribution as its own path. Any retail console release is a separate publishing track.
- [ ] Track incoming bugs using game version, platform, save, and replay. Keep a last-known-good package, smoke-test hotfixes across affected adapters, and keep supported saves readable across updates.
- [ ] **Exit.** Godot 1.0 is public and verified on its supported targets. The console program is complete when all seven requested ports have passed their stable release gates and are available through their documented distribution paths.

## 6. Local city generation and cached worlds

- [ ] Keep Barcelona / Ash Market as the default bundled map and first save-slot scenario. Build local maps only when a player explicitly starts a new local-city world.
- [x] Convert the current bounded OSM extract into a content-addressed local-metric chunk with road paths, building footprints, projection, bounds, and attribution. Road intersections, blocks, entrances, rendering, and navigation still need to share this geometry before local cities become playable.
- [ ] Tie exactly three save slots to stable map-chunk hashes. Keep chunks in a separate app-private cache, support offline reload, report missing chunks, and provide safe save migration and recovery.
- [ ] After the playable local-city loop works in one bounded area, prototype larger cities such as Cincinnati, London, and New York from versioned extracts. Split them into streamable chunks and preserve source revision, converter version, attribution, and license metadata.
- [ ] Verify data provenance, attribution, and distribution obligations for the chosen sources before public builds. Test source gaps, disconnected roads, dense downtown tiles, and reproducible regeneration. Let players select a city manually and seed a starting survivor group for that scenario. [OpenStreetMap licensing and attribution](https://www.openstreetmap.org/copyright)
- [ ] Validate a city scenario from first rescue to reclamation. Expand to additional city shapes only once generation, memory, balance, and traversal checks pass.

## 7. Shared online city campaigns

- [ ] Run the portable C++ core as a headless authoritative server for a small private co-op district. Validate player commands server-side, send filtered snapshots and events, handle reconnects, and prove persistence through a restart.
- [ ] Prototype one persistent shard with opt-in accounts, durable settlement and territory ownership, contention rules, backups and restore drills, abuse reporting, moderation, and load tests. Define costs and capacity goals before enlarging the playtest.
- [ ] Link regional city shards with shared rescue events and recovery goals so players around the world can contribute without running one planet-sized real-time simulation.
- [ ] Gate a persistent public-world/MMO scale on repeatable shard recovery, acceptable latency and operating cost, fair progression, moderation staffing, and a sustainable content plan. Decide online platform support using each client's networking, account, and deployment capabilities.

For the default-versus-local world split, slot schema, chunk cache, and online shard phases, see [world, save, and online plan](docs/world-save-online-plan.md). Do not begin persistent public-server work before the offline save and deterministic map contracts are stable.

## Decisions that can block the schedule

| Decision | When it needs an answer | How to close it |
| --- | --- | --- |
| Proteus repository and playable SDK matrix | Milestone 0 | Pin a revision, inventory backends and available hardware, and run the shared smoke test |
| Godot Web extension and hosting model | Milestone 0 | Demonstrate a cold launch and save round-trip on the real host or schedule the custom template fallback |
| Common C++ runtime and constrained profiles | Initial baseline in milestone 0, final limits in milestone 2 | Compile with every SDK and run the siege fixture on Wii and original Xbox before content scales up |
| Supported PC, Android, and Web device tiers | Before alpha | Test representative hardware and browsers and commit to measurable budgets |
| Storefronts, signing, and console release channels | Before beta | Verify account and distribution access and produce a clean install from the chosen channel |
| Campaign production capacity | After the slice | Measure time to author and validate one district, then size the remaining production backlog |
