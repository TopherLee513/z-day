# Z-Day

A 3D zombie survival strategy game with a portable C++ simulation and a Godot client. See the [game brief](Z-Day.md) and [development milestones](MILESTONE.md).

See the [implementation roadmap](ROADMAP.md) for feature order and [AGENTS.md](AGENTS.md) for contributor instructions.

## Play Ash Market

Start a patrol and survive three raids on a fictional block. A patrol lasts 60 seconds unless you skip ahead. Bring Jo home from HELP before the third raid.

- **Select** by tapping a survivor or their name. White rings mark selected units. Start with no selection.
- **Move** by tapping open pavement or a supply marker. Orders replace only the selected survivors’ routes. Reassign people while the others continue their trips.
- **Group** by dragging a box, tapping Select all, or turning Multi on and tapping people to add or remove them. On desktop Shift also toggles membership. Turn Multi off for single selection. People can share a tile. Use the roster to pick someone in a crowd.
- **Deliver** with Go home. Each survivor carries one load. Only the first eligible arrival claims a cache. Ties go to the earlier roster entry. Escorting Jo home unlocks a third selectable unit.
- **Defend** by keeping at least one survivor home to reduce raid damage by one. The three raids deal two, three and four damage before defense. Each consumes one meal per person. Keep walls above zero. Wait for raid requires the whole crew home and idle.

Tap one name to see gender, movement speed, distance walked in cells, deliveries, load and skills. Foraging sets meals per food delivery. Carpentry sets wall points per wood delivery.

| Survivor | Gender | Cells per second | Foraging | Carpentry |
| --- | --- | ---: | ---: | ---: |
| Mara | Woman | 20 | 4 | 2 |
| Eli | Man | 10 | 3 | 3 |
| Jo | Nonbinary | 10 | 5 | 2 |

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

Run after staging and importing the project. The first test checks projection and pathfinding. The second uses viewport clicks to exercise controls, five deliveries, a horde approach, victory, restart and defeat.

```sh
godot --headless --path _build/z-godot --script res://tests/block.gd
godot --headless --path _build/z-godot --script res://tests/patrol.gd
godot --headless --path _build/z-godot --script res://tests/selection.gd
```
