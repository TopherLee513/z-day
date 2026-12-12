# Z-Day

A 3D zombie survival strategy game with a portable C++ simulation and a Godot client. See the [game brief](Z-Day.md) and [development milestones](MILESTONE.md).

See the [implementation roadmap](ROADMAP.md) for feature order and [AGENTS.md](AGENTS.md) for contributor instructions.

## Play Ash Market

Start a patrol and survive three raids on a fictional block. You have a runner and a shelter keeper. Bring a third survivor home before the final raid. A full patrol lasts 60 seconds unless you choose to skip ahead.

1. Tap a **FOOD**, **WOOD** or **HELP** marker. The runner walks around buildings. Tap open pavement to redirect the runner.
2. Tap **Go home** after pickup. A runner carries one load. Food adds three meals, wood restores two wall points and HELP adds a survivor. Each site can be used once.
3. Every 20 seconds the crew eats one meal per person. The three raids deal two, three and four damage respectively. Being at home reduces each hit by one. Keep walls above zero. The left panel shows the cost at your current position.
4. **Wait for raid** skips directly to the next attack while at home. **Pause** stops the clock. **Play again** resets the block after victory or defeat.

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
```
