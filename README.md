# Z-Day

A 3D zombie survival strategy game with a portable C++ simulation and a Godot client. See the [game brief](Z-Day.md) and [development milestones](MILESTONE.md).

See the [implementation roadmap](ROADMAP.md) for feature order and [AGENTS.md](AGENTS.md) for contributor instructions.

## Play Ash Market

Lead two survivors through nine connected fictional blocks. Eighteen people and 36 infected start in small groups across 45 buildings and surrounding streets. Clear every infected and pending infection to win. Losing the entire controlled crew ends the run. There is no deadline.

![Ash Market with two rooftop garden plots](docs/ash-market.png)

**First day**   Select Eli, open **Home block**, assign him to the garden and return to the streets. Once he finishes searching, his carpentry gives you three wood. Spend it on a second plot. Send Mara to the workshop roof for her first weapon.

### Commands

- Tap a green survivor or roster name to select. White rings show the selection. Drag a box, toggle Multi, hold Shift or use Select all to form groups. The team button cycles through roster pages.
- Tap a square on the district map to change blocks without dropping your selection. Find unit centers the block of the inspected character. The map shows every group for prototype testing.
- Tap a street or roof to move. Each building has one shared interior location reached through its south door. Figures shown on a roof represent people inside. Tap open pavement to leave.
- Approach blue survivors within two cells and clear sight to recruit them. Tap a blue or red unit to inspect it. With a crew selected, this also orders the crew to that position.
- Tap FOOD or WOOD to collect one load per person, then Go home to deliver. Foraging sets the number of meals delivered. Carpentry sets the wood yield and each wood delivery also repairs one wall point. Injured crew resting at home can spend one meal every two seconds to regain up to 15 HP. Each wall point halves one incoming hit at home.

### Scavenging and settlement

A question mark marks an unsearched building. Stop inside for three seconds while out of combat. One person claims the stash. Return with an empty pack for food or wood. Weapon finds equip automatically and upgrade the collector through Sparrow, Rook and Kestrel, each adding four damage over the previous tier. Someone already at the highest tier leaves that stash for another survivor.

Select one survivor and open **Home block** to assign them to a vacant building. This pauses the game. Returning to the streets starts the trip. Assigned workers deliver their loads on site. Giving another move order ends their assignment. Clear infected occupants before assigning staff.

| Building | Effect while staffed |
| --- | --- |
| Garden | Harvest two meals per plot every 40 seconds. Growth pauses when vacant. |
| Workshop | Restore two wall points every 20 seconds, up to 8, 12 or 16 by level. |
| Clinic | Recover five HP every five seconds for crew out of combat in B2. |
| Kitchen | Save one meal at dinner if at least one is stocked. |
| Lookout | Extend wall protection to crew across B2. |

Dinner is every 90 seconds. Each crew member needs one meal. Missing dinner costs 20 HP and raises fatigue to 100%. Upgrades cost three then five wood. Each adds a rooftop plot and four wall points. A green rooftop light shows a working facility.

![Staffing and upgrades](docs/home-block.png)

### Encounters

Infected detect people within five cardinal steps of clear sight, pursue the last observed position and attack on contact. Buildings block vision. Occupants see each other and the cell outside the door. Crew members automatically fight at close range. Fighting increases damage and perception extends warning range.

Survivors start at 100 HP. Moving and fighting raise fatigue. At 75% they move and fight more slowly. Stop to recover, preferably indoors or at home. Infected have 75 HP, no skills and no exhaustion penalty.

Each damaging infected hit has a 3% chance to start a 15-second conversion. The unit turns gold and shows a countdown. If still alive at expiry, they switch sides where they stand and lose skills, orders and cargo. Separate them from the group before they turn.

On Android use the ARM64 debug APK in landscape. To play from source, stage the project below and run it in Godot 4.5. The prototype has no persistent save.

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
```
