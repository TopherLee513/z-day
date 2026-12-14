# Working on Z-Day

Read README.md for builds, ROADMAP.md for dependencies and MILESTONE.md for acceptance criteria. Inspect git status and nearby code before editing. Preserve unrelated local work.

## Integration

- Keep main for approved snapshots. Start each feature from current dev with git switch -c feature/<topic> dev after fetching origin and checking for divergence. Never force-push shared branches.
- Give each branch one deliverable. List the files and public interfaces it owns. Check active branches for overlapping changes. Land shared contracts first, then branch dependent work from updated dev. Serialize edits to main.gd, build presets and shared headers.
- Before integration, compare against current dev, merge in any intervening changes and rerun affected tests. Resolve behavioral conflicts even when Git merges cleanly. Update the checklist in the integration commit if multiple branches need it.
- Record test commands, outcomes and untested platforms. Push or merge only within the user's authorization. Keep credentials, build trees, imported caches, exports and raw GIS downloads outside version control.

## Architecture

- src/z-core owns deterministic gameplay. Use portable C++17, integer cell coordinates and fixed ticks. Specify iteration order, tie breaks and invalid command behavior. Keep engine objects, wall time and I/O out of simulation logic.
- src/z-godot translates commands and snapshots. z-project owns scenes, input and presentation. Edit sources here and regenerate _build/z-godot. Never duplicate collision or occupancy rules in a scene.
- Use zero-based (x,y) cells mapped to Godot (x, elevation, z). Place actors at cell centers. Test bounds, obstacles, route cancellation and repeated runs when changing movement.
- Keep GIS conversion offline. Record provenance, source revision, projection, units, attribution and fallback rules. Use small synthetic fixtures for routine tests.
- Model terrain, seasons, resources, relocatable bases and faction plans in `z-core`; expose stable IDs and derived presentation data through `src/z-godot`. Do not make a scene own authoritative park, tree, ownership or movement rules.
- Treat map-size, save-layout and controlled-survivor changes as shared-contract work. Extend the save schema with explicit version migration before adding persisted world state, and keep the current 5x5 Ash Market fixture available for compatibility tests.
- Plan for one player-controlled survivor with autonomous companions. UI selection may inspect or issue group orders, but it must not silently restore whole-roster direct control as the campaign's primary loop.
- Keep the Android campaign playable without sign-in or a network. Online identity belongs in a platform adapter; the authoritative C++ server owns all shared simulation changes.

## Verification

Run from the repository root. For core changes run cmake --preset core, cmake --build --preset core and ctest --preset core. For client or bridge changes configure the godot preset per README, build stage-godot and launch the staged scene with Godot 4.5. Run applicable headless scripts and inspect output for script or extension errors. Check camera framing, input and readability interactively when a display is available. Distinguish host checks from exported device tests. Run git diff --check and inspect staged files before committing.
