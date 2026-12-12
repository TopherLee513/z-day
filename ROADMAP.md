# From one block to downtown Cincinnati

The first playable test is whether a player can see a clear route to supplies and decide who should leave shelter. Keep the synthetic block as a permanent, fast regression fixture. Follow the [release gates](MILESTONE.md) for platform proofs and ship criteria.

| Order | Branch from dev | Scope and acceptance |
| --- | --- | --- |
| 1 | feature/city-block | One block, perimeter streets, sidewalks, alley and distinct buildings. A click across a building takes a shortest walkable route. Reject occupied cells. |
| 2 | feature/district-format | Extract the fixture into a versioned district model in z-core. Validate dimensions, stable IDs, footprints, spawns and connectivity. Round-trip the fixture and compare routes. |
| 3a | feature/scavenging | Extend core commands and events. Select a survivor, walk to a cache, carry food home and deplete the cache exactly once. Test replay and interruption. |
| 3b | feature/cincinnati-import | After 2, work independently in tools/maps and tests/fixtures. Convert one downtown block into the same format. Verify attribution, deterministic output and reachable entrances. |
| 4 | feature/settlement-loop | After 3a, add recruitment, jobs, sight-based pursuit and victory or defeat. Save before an encounter and reproduce the outcome after reload. |
| 5 | feature/downtown-slice | After 3b and 4, compare the same scenario on both maps. Measure load time, memory and frame time on desktop, Android and Web before expanding the district. |

Only 3a and 3b are designed to run concurrently. Freeze the format at step 2. Integrate schema changes separately before either consumer relies on them. Keep platform proofs running alongside the loop and defer city streaming until the district fits the smallest tested device.

## Playable checkpoint

The [Ash Market district](README.md#play-ash-market) connects nine blocks into a 48 × 36 grid. Survivor groups and infected encounter one another through sight and building entrances. Keep encounters driven by people moving through the world. Avoid timed waves. The fixture is compiled into the core. The general district reader, round-trip checks and Cincinnati conversion remain open.

The continuous camera, personal packs, Road Crew, off-duty routines and autonomous neighbors are playable. Each of 135 containers tracks depletion independently. B2 supports staffing, rooftop farming, stockpiles, scavenging, equipment and upgrades. Play-test the first three dinners with a two-person crew and a larger group. Check whether travel and food costs leave enough time for recruiting.

Next, play-test on a phone. Check crowded room selection, cross-block movement, warnings and visibility of incubation timers. Compare idle and pursuit frame times before increasing the population. Preserve entity IDs, infection timers, routes and random state in the save format.

See the [Cincinnati data pilot](docs/cincinnati.md) for extraction and validation details.
