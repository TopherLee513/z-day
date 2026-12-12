# From one block to downtown Cincinnati

The first playable test is whether a player can see a clear route to supplies and decide who should leave shelter. Keep the synthetic block as a permanent, fast regression fixture. Follow the [release gates](MILESTONE.md) for platform proofs and ship criteria.

| Order | Branch from dev | Scope and acceptance |
| --- | --- | --- |
| 1 | feature/city-block | One block, perimeter streets, sidewalks, alley and distinct buildings. A click across a building takes a shortest walkable route. Reject occupied cells. |
| 2 | feature/district-format | Extract the fixture into a versioned district model in z-core. Validate dimensions, stable IDs, footprints, spawns and connectivity. Round-trip the fixture and compare routes. |
| 3a | feature/scavenging | Extend core commands and events. Select a survivor, walk to a cache, carry food home and deplete the cache exactly once. Test replay and interruption. |
| 3b | feature/cincinnati-import | After 2, work independently in tools/maps and tests/fixtures. Convert one downtown block into the same format. Verify attribution, deterministic output and reachable entrances. |
| 4 | feature/settlement-loop | After 3a, add recruitment, jobs, nightly pressure and victory or defeat. Save before dusk and reproduce the outcome after reload. |
| 5 | feature/downtown-slice | After 3b and 4, compare the same scenario on both maps. Measure load time, memory and frame time on desktop, Android and Web before expanding the district. |

Only 3a and 3b are designed to run concurrently. Freeze the format at step 2. Integrate schema changes separately before either consumer relies on them. Keep platform proofs running alongside the loop and defer city streaming until the district fits the smallest tested device.

## Playable checkpoint

The [Ash Market patrol](README.md#play-ash-market) compresses three days into three 20-second raids. It uses two independently controlled survivors, a recruit, automatic repairs and a single shelter. This tests the delivery and defense loop before introducing job scheduling. The fixture is compiled into the core. The general district reader, round-trip checks and Cincinnati conversion remain open. Keep the patrol as a regression test while adding them.

Next, test on a phone and record missed taps, time to first delivery and whether the reason for each loss is clear. Then finish the district format and verify identical routes before and after serialization.

## Longer scenario proposal

Start two survivors at a shelter with four meals and zero materials. Each of three days lasts four minutes of daylight and two minutes of night. One worker can recover supplies while the other maintains shelter. Spend two materials to repair a breach. Consume one meal per survivor at dusk. A hungry survivor misses the next work shift. Rescue a third survivor and keep the shelter and two connected supply sites occupied through the third dawn to win. Lose if the shelter falls, everyone dies or the final deadline passes without control. Tune these values after timed playtests.

See the [Cincinnati data pilot](docs/cincinnati.md) for extraction and validation details.
