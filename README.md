# Z-Day

A 3D zombie survival campaign with a portable C++ simulation and a Godot client. The current build is still an RTS-style prototype; the planned campaign directly controls one survivor while companions, settlements, and rival communities act autonomously. See the [game brief](Z-Day.md), [roadmap](ROADMAP.md), and [development milestones](MILESTONE.md).

See the [Barcelona-inspired district notes](docs/barcelona-eixample.md), [authored city plan](docs/authored-city-plan.md), [horde infestation plan](docs/zombie-infestation-plan.md), [optional AR plan](docs/ar-mode-plan.md), [implementation roadmap](ROADMAP.md), and [AGENTS.md](AGENTS.md) for contributor instructions.

The illustrated eight-panel campaign opening, with dialogue lettered in speech balloons, Barcelona location labels, panel camera moves, skip, and replay, is documented in [INTRO.md](INTRO.md). **Story recap** is available from the title screen.

## Play Ash Market

Lead six named survivors through 25 connected fictional blocks. Fifty-four survivors and 100 infected start in small groups across 175 buildings and surrounding streets. Clear every infected and pending infection to win. Losing the entire controlled crew ends the run. There is no deadline.

The 5x5 Barcelona-inspired district is centered in a 176x156 world, with 48 traversable cells of grassland, groves, and rocky clearings around the city. The wilderness uses grouped tree stands and open clearings rather than scattered ground slabs. Existing territory and building IDs stay tied to the original 25 blocks. Save version 7 adds installed base utilities while preserving older saves and migrating legacy actor and route coordinates. Natural woods remain presentation scenery; shared terrain collision and renewable harvesting remain future work.

Four rival factions begin with five people each. They scavenge supplies across territory they control, recruit when their food and health can support it, retreat hurt members, use medicine, slowly reinforce outposts, and avoid expanding into blocks with nearby infected. Their groups have independent territory, resources, building levels, and survivor progression. Groups at war raid and capture one another's blocks after defenders are eliminated, while neutral and allied relations remain non-hostile.

Unaffiliated survivors are active too: they search nearby buildings for supplies, use food and medicine, retreat into safe buildings, and barricade a refuge with scavenged timber. Their appearance and skills persist as they survive and gain experience.

The current visual pass uses low-sided capsule and sphere meshes for clearer survivor and dog silhouettes, with a filmic color grade and ambient fill to keep faces and clothing readable. Selected survivors get a pulsing additive shader ring. Scheduled rainstorms add low-cost rain particles and occasional lightning. The home refuge has a fenced yard, a treeline behind the house, and visible generator, solar, and water tank props as the crew installs infrastructure.

Two stray dogs can be found while exploring. They attach to a nearby crew member and follow automatically. A dog helps its handler search containers faster, bites nearby infected, raises morale for nearby survivors, and protects the home garden from pests for a small food bonus. Dogs have their own health and can be hurt in combat.

![A large connected world](docs/district.png)

**Default scenario:** Barcelona-inspired Ash Market. It stays bundled and playable offline. The location-based map generator has been retired. The next world pass will expand the authored city with a readable transition from dense urban blocks through mixed-use neighborhoods into lower-density suburbs, parks, and woodland.

**Campaign direction:** The target is a one-time paid offline campaign with one active survivor, a small autonomous field party, territory-limited community growth, seasonal food and heating pressure, renewable woodland resources, convertible residential parks, and headquarters relocation. Those systems are being introduced in stages; the current interface can directly select multiple survivors. Online co-op and optional Google sign-in come after the offline save and campaign foundations. Login will not gate local play.

**First run** — Select Mara and tap a house in C3. C3 is a residential home block: survivors work and rest in its houses. Open **Pack & jobs** at her house to search its containers. For high-value store loot, head into the neighboring commercial blocks. While Mara scavenges, Eli can tend the rooftop garden. Send Mara home to deliver the materials she collects and resume automatic work.

**Salvage hotspots** — Grocery stores hold meals and water; gas stations may still have water, ammunition, and emergency gear; police stations are the best place to search for weapons, ammo, and armor; hospitals hold medicine and rare medical manuals; hardware stores hold timber, tools, and rare repair manuals. Open **Pack & jobs** while a survivor is inside to see the location type, icon, and expected supplies before searching its containers.

Residential bookshelves and bedside tables can hold books, cards, and batteries; commercial lockers may hold a handheld game or music CD. Reading, listening, or playing lifts morale and reduces a little fatigue. The handheld is reusable but spends a battery each time. Survivors can also use morale loot automatically during scheduled free time.

The startup menu uses original Ash Market key art. The menu, HUD, crew and territory drawers, save screen, options, and field panels share a flat charcoal interface with blue actions, squared controls, and icon-led navigation. Open **Options** for touch, PC, or controller help, independent music and sound-effect volume sliders, mute toggles, and a saved Perspective/Orthographic camera switch. Perspective stays overhead when zoomed out and lowers its viewing angle as you zoom close. Zoom with touch pinch, mouse wheel, +/− keys, or the controller's right/left triggers. Settings persist on the device. A separate low, looping score plays on the title screen and during gameplay, with a short crossfade between them. Choose simulation speed from **1×** to **10×** in the bottom HUD; **1×** is the default.

The campaign clock advances at 20 deterministic simulation ticks per second at 1×, independent of rendering cadence. Options can accelerate it through 10×.

Single-selecting a survivor opens their dossier and follows them closely. Closing the dossier or issuing another world order returns to the previous map zoom in the selected camera mode. Relevant work and actions award persistent, individual skill XP. Knives, machetes, and baseball bats are common scavenged weapons; firearms are concentrated in police and fuel-station caches.

### Explore and command

- Drag the street view to pan. Zoom with +/− or the mouse wheel. Arrow keys pan on desktop. Tap the minimap to jump to a block. The white rectangle shows the current view. All 25 blocks simulate continuously.
- Touch uses tap select/order, drag pan, and pinch zoom. PC uses left click to select, right click to move, Shift to add to selection, drag to pan, wheel or +/− keys to zoom, and WASD or arrows to pan. Controller uses the left stick to pan, right stick to move the pointer, A to select/order, B to clear selection, X to toggle group select, and right/left triggers to zoom in/out; LB/RB also step the zoom.
- Tap a survivor or name to select them. Use **Box** on the bottom HUD for drag selection; Shift-drag also works. **Multi** and Shift toggle individual membership. **Select all** skips survivors assigned to home jobs; **Find unit** centers on the inspected person's block.
- Tap a street or roof to move the selection. A building has one shared interior behind its south door. Figures on roofs represent occupants. Tap open ground to leave.
- Approach unattached blue survivors within two cells and clear sight to recruit them. Select a different destination to redirect a group while traveling.

[View the full district](docs/district.png)

### Expand your territory

Use the minimap to inspect control: green is yours, faction colors show rival territory, gold marks an available frontier, red marks a dense infected stronghold, and gray is unclaimed. Small colored dots show residential, commercial, and industrial zones. Tap a block on the minimap; the action button names that block and the status line lists its requirements. **Settle** needs five living survivors, ten food, ten wood, a connected frontier, and a cleared block; each further claim raises the crew requirement. **Take** also requires rival defenders to leave. If a requirement is missing, tap the action to see the exact blocker. Select an armed Road Crew member and tap a hostile faction survivor to fire; nearby crew engage together and retreat when outnumbered, hurt, or exhausted. Settled blocks gain a visible outpost, perimeter fencing, and gates. Fortify an outpost up to level three to reduce damage to defenders. Link adjacent fortified blocks for five food and five wood; linked blocks form a larger base and produce the connected blocks' zone-specific yields each day.

Blocks now have residential, commercial, or industrial identities. The C3 home block is residential, with houses, gardens, and coops; staffed residents live and work there. Residential blocks produce food and restore fatigue faster indoors. Commercial blocks hold groceries, gas stations, police stations, hospitals, and hardware stores with higher-value loot. Industrial blocks favor timber and supply an ammunition trickle to a connected base. The minimap's small dot shows the zone. Four outbreak blocks start with dense infected clusters and are marked red; clear them with a prepared crew before claiming them. Taller apartments and civic buildings are identifiable firing positions: armed Road Crew survivors move to an elevated building when they spot a target visible from its roof.

### Road Crew and free time

The Road Crew is capped at five. Direct movement orders away from home put the selected people on Road Crew duty. Use **Pack & jobs** to switch one person explicitly. They sweep block by block, loot buildings, roadside supplies, and nearby infected remains, then return when their packs fill, health falls, or fatigue rises. Crew members automatically engage nearby infected, use carried medicine on wounded Road Crew members beside them, and retreat to safety when isolated or hurt. Food and timber go to settlement resources; medicine and water go into the home stockpile. **Go home** recalls them to C3.

After the opening ten seconds, available residents are matched to safe vacancies by job aptitude. The kitchen and clinic are staffed before optional roles whenever safe workers are available; stronger cooks and medics get priority. A survivor's strongest work skill gets priority when several people want another position; ties resolve by roster order. Pack & jobs shows the selected survivor's best-fit role before you assign them. Occupied jobs remain reserved during staggered breaks. Free time lets residents wander around C3 and restores morale. Taking damage and missing meals hurt morale. Below 30 morale, movement costs extra fatigue. A manual job assignment overrides the automatic choice.

### Scavenging and personal equipment

![Container search and individual pack](docs/containers.png)

Each of 175 buildings holds three individually depleted containers. A question mark means something remains. [See the new start screen](docs/start.png), [city overview](docs/district.png), and [home block](docs/home-block.png). The first search starts automatically while stationary and out of combat. Open **Pack & jobs** inside a building to pick a specific fixture. Each search takes three seconds, or about half that with a healthy dog nearby. Interrupted or competing searches cannot duplicate loot.

- Six slots per person hold rations, water, timber and bandages. Tap a usable slot to consume it. Water or rations remove 40 fatigue. Bandages restore up to 30 HP.
- Separate fictional weapon and armor slots upgrade automatically to tier three. Armor reduces incoming damage. Shooting contributes to the Road Crew combat bonus when equipped.
- Armed survivors carry a limited magazine. Tap a visible infected within weapon range to order the selected shooters to fire; loot firearm caches to upgrade weapons and collect ammunition, then reload from Pack & jobs.
- Green and amber street crates are world pickups, not floating action buttons. Road Crew survivors automatically collect them during their block sweep; a selected survivor can collect one by moving over it. Gardening produces settlement food, while containers and street salvage supply food and timber. Delivering food earns meals according to foraging. Carpentry sets wood yield and each timber item also repairs one wall point.
- Rare commercial cabinets can hold a medical manual; industrial toolboxes can hold a repair manual. Studying them permanently raises Medicine or Carpentry by one, up to the skill cap. A manual brought home is studied by its carrier.
- Injured crew resting at home can spend one meal every two seconds to regain up to 15 HP. Each wall point halves one incoming hit at home.

### Neighboring communities

Four groups occupy the city corners. They search controlled buildings for food, wood, and medicine, carry resources back, recruit when supplies and territory allow, train through work, and attempt expansion before spending on extra fortification. Hurt or exhausted members retreat to their home block. Stacked crates indicate faction construction levels; walls and outposts show block fortification. Higher levels improve local defense. Orange crews are hostile, purple crews neutral and cyan crews allied. Tap **Neighbors** to check their population and supplies. A two-meal gift moves relations one step toward alliance. Living allies with surplus food send a meal at dinner.

[View the neighbors panel](docs/neighbors.png)

### Home block


Select one survivor and open **Home block** to assign them to a vacant building. This pauses the game. Returning to the streets starts the trip. Assigned workers deliver their loads on site. Giving another move order ends their assignment. Clear infected occupants before assigning staff.

| Building | Effect while staffed |
| --- | --- |
| Garden | Harvest two meals per plot every 40 seconds. Growth pauses when vacant. |
| Workshop | Restore two wall points every 20 seconds, up to 8, 12 or 16 by level. |
| Clinic | Recover three HP plus the medic’s skill every five seconds for crew out of combat in C3. |
| Kitchen | Save one meal at dinner if stocked. A cook with skill 4 or higher saves a second when two meals are available. |
| Lookout | Extend wall protection to crew across C3. |

Dinner is every 90 seconds. Each crew member needs one meal. Missing dinner costs 20 HP and raises fatigue to 100%. Seasons change every ten in-game days. Summer gardens grow faster and yield more; gardens pause during winter. Winter uses the timber stockpile as provisional heating fuel, and a shortage lowers morale and raises fatigue. Rare generators improve clinic healing, solar panels reduce winter wood use, and water tanks collect two water per day plus two more on storm days. Bring them home in a survivor's pack to install them; the yard and house roof show what is installed. Upgrades cost three then five wood. Each adds a rooftop plot and four wall points. A green rooftop light shows a working facility. Strong perimeter upgrades require a Workshop worker with Carpentry 2 or higher.

![Staffing and upgrades](docs/home-block.png)

### Encounters

Infected wander between encounters in small groups and move at about one-third the pace of a rested survivor. They detect people within five cardinal steps of clear sight, pursue the last observed position and attack on contact. Buildings block vision. Occupants see each other and the cell outside the door. Select survivors and tap/right-click an infected to order a direct attack; armed crew shoot when they have ammunition and range, while unarmed crew close for melee. Assigned fighters judge the nearby numbers before engaging automatically, and nearby survivors improve the odds. Infected deal more damage when supported by a larger horde. A rare, seeded roaming horde can cross a large part of the map; it pauses its march to pursue visible survivors. Fighting increases damage and perception extends warning range.

Survivors start at 100 HP. Moving and fighting raise fatigue. At 75% they move and fight more slowly. Stop to recover, preferably indoors or at home. Infected have 75 HP, no skills and no exhaustion penalty.

Each damaging infected hit has a 3% chance to start a 15-second conversion. The unit turns gold and shows a countdown. If still alive at expiry, they switch sides where they stand and lose skills, orders and cargo. Separate them from the group before they turn.

Open **Save slots** from the menu for three offline slots with save, resume, and confirmed delete actions. Saves include simulation state, random state, and current routes; checksums reject damaged files and a previous valid copy is retained. The initial save format is versioned and tied to the matching game build; cross-version migration is not implemented yet. Generated city chunks are cached separately by content hash, but cannot be loaded as playable worlds in this build.

On Android use the ARM64 debug APK in landscape. To play from source, stage the project below and run it in Godot 4.5.

## Build the core

The repository presets require CMake 3.21 or later, Ninja, and a C++17 compiler.

```sh
cmake --preset core
cmake --build --preset core
ctest --preset core
```

Proteus can add `src/z-core` with CMake's `add_subdirectory` and link `zday::core`. For an SDK-native build, compile `src/z-core/simulation.cpp` with the console compiler and add `src/z-core/include` to the include path. Drive the simulation at `zday::Simulation::ticks_per_second` and read its state with `snapshot()`.

## Build and stage the Godot project

Use Godot 4.5 and Python 3. From the repository root, fetch the matching C++ bindings and select a build mode.

```sh
git clone --depth 1 --branch godot-4.5-stable https://github.com/godotengine/godot-cpp.git _build/deps/godot-cpp
cmake --preset godot
cmake --build --preset godot
cmake --build --preset stage-godot
```

The `godot` build compiles the core and native extension under `_build/godot`. The `stage-godot` build also installs the project into `_build/z-godot` with this GDExtension layout:

```text
_build/z-godot/
├── project.godot
└── addons/z-day/
    ├── z-day.gdextension
    ├── z-day.gdextension.uid
    └── bin/
        └── platform libraries
```

The source descriptor lives in `z-project/addons/z-day/` and resolves library paths relative to itself. Make source changes in `z-project/` and rerun staging to install them. Open the staged copy in Godot.

```sh
godot --editor --path _build/z-godot
```

Use a desktop compiler for the platform you want to run or export. If your Termux session sets Android cross-compiler flags globally, clear them for the native core configure with `env -u CFLAGS -u CXXFLAGS -u LDFLAGS cmake --preset core`. For example, use a GNU/Linux toolchain for Linux when building from Termux. Linux arm64 works for editor development, while the bundled Linux export preset targets x86_64.

To add Android and Web libraries to the same staged project, set `ANDROID_NDK_ROOT` to the Android NDK path and activate the Emscripten SDK that matches your Godot Web templates.

```sh
cmake --preset godot-android
cmake --build --preset stage-android

cmake --preset godot-web
cmake --build --preset stage-web
```

Staging a target adds or updates its library while retaining the other target libraries in `addons/z-day/bin/`. Stage the editor's native library and the library for the export architecture. Run the main scene to try the Ash Market patrol.

## Export from Godot

Install the matching Godot export templates, then export from the staged project using **Project → Export**. Android signing and SDK settings belong in the editor configuration or environment.

| Godot export preset | Default output |
| --- | --- |
| Linux x86_64 | `_app/linux/z-day.x86_64` |
| Windows x86_64 | `_app/windows/z-day.exe` |
| Android ARM64 | `_app/android/z-day.apk` |
| Web | `_app/web/index.html` and companion files |

The native presets use debug builds by default. For release builds, reconfigure the corresponding preset with `-DCMAKE_BUILD_TYPE=Release -DGODOTCPP_TARGET=template_release` and restage before exporting. The Web preset enables extensions and uses the single-threaded template. Serve it over HTTP on localhost or HTTPS on a host configured for cross-origin isolation. [Godot 4.5 Web export](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_web.html)

## Patrol regression checks

Run after staging and importing the project. These scripts check camera picking across all blocks, room entry, starting population, pause, delivery, restart, selection, recruitment, staffing, harvesting progress, equipment and upgrades. Run the core tests for combat, conversion, fatigue and scenario endings.

```sh
godot --headless --path _build/z-godot --script res://tests/block.gd
godot --headless --path _build/z-godot --script res://tests/patrol.gd
godot --headless --path _build/z-godot --script res://tests/selection.gd
godot --headless --path _build/z-godot --script res://tests/settlement.gd
godot --headless --path _build/z-godot --script res://tests/field.gd
godot --headless --path _build/z-godot --script res://tests/poi.gd
godot --headless --path _build/z-godot --script res://tests/menu.gd
godot --headless --path _build/z-godot --script res://tests/zombie_strongholds.gd
```
