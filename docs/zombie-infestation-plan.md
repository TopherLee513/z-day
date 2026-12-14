# Zombie block infestation plan

The minimap and territory panel now identify a **zombie stronghold** when a block contains at least five infected; the blocker message recommends weapons, ammunition, medical support, and a retreat route. Settlement is blocked until all infected in the target block are cleared. This is a visible occupancy/assault state, not yet autonomous zombie territory. Keep the player, factions, and infected competing over the same block graph as the world expands.

## Proposed horde loop

1. Count living infected per block and identify a stronghold at a tunable population threshold. Show its population and danger level on the minimap and block panel.
2. Give each horde a deterministic rally block and a bounded goal: reinforce a nearby stronghold, move toward noise or prey, or disperse when threatened. Do not spawn wave timers.
3. When a horde reaches and holds an unclaimed block, mark it zombie-controlled. A neighboring block can become contested as infected move there; occupation alone should not instantly spread control across the map.
4. Make a stronghold materially harder to clear: infected occupants rally from nearby streets/buildings, defend interiors and rooftops, and respond to noise. Preparation options include weapons/ammunition, medical support, scouting, a distraction, and a retreat route.
5. Clearing the last infected releases the block for settlement or faction claims. A later horde can contest it again. Rival factions should avoid or prepare for strongholds, and can lose territory when a horde overwhelms them.

## Simulation and persistence rules

- Store horde IDs, stable goal/tie-break order, occupation/contest state, and per-block pressure in `z-core`, never in the map or presentation layer.
- Keep deterministic tick processing and seeded movement. Bound update cost per tick and test repeated runs, map edges, buildings, protected settlements, and simultaneous faction/zombie claims.
- If control/pressure is derived only from living unit positions, document that it can change as infected wander. If a held claim survives temporary absence, serialize it and add an explicit save migration before enabling it.
- Separate visible occupancy from actual ownership: zombie-held blocks must not be mistaken for player or faction territory, and UI actions must explain whether a block is occupied, contested, or cleared.

## Acceptance

A seeded unattended run shows hordes consolidating, contesting and losing blocks without scripted waves. A prepared player can scout, assault, and clear a stronghold; an unprepared assault has a readable retreat opportunity. Save/load and a repeated seed reproduce the same block-control timeline.
