# Authored city expansion plan

## Goal

Build one large, continuous, hand-authored-feeling city that moves from Barcelona-inspired dense streets to mixed-use neighborhoods, residential suburbs, parks, and a wooded edge. The world should support believable scavenging and settlement decisions at every distance. It should stay deterministic, work offline, and be designed for play rather than trying to reproduce a phone user's real location.

Keep Barcelona / Ash Market as the recognizable starting scenario and preserve its current 5x5 district as a compatibility fixture. Expand outward in stages. The current 48-cell scenic border is open land beyond the 5x5 city core. Its grouped groves and clearings are presentation scenery without authoritative terrain collision or harvest rules.

## Neighborhood structure

Use a continuous connected street graph and vary block sizes and building density by district. Avoid covering every block edge with walls; walls belong to settlements and defensible sites, while ordinary streets should read as open, navigable public space.

| District | Layout and landmarks | Gameplay role |
| --- | --- | --- |
| Ash Market / Eixample core | Tight regular blocks, apartments, courtyards, corner shops, market streets | Dense loot, many interiors, high infected pressure, defensible home lots |
| Civic and medical quarter | Hospital, police station, school, municipal buildings, transit plaza | Rare medicine and equipment, rescue objectives, strong noise and faction interest |
| Commercial avenues | Supermarket, hardware shop, gas station, garages, restaurants, small plazas | Food, tools, fuel, vehicles, exposed high-value scavenging |
| Row-house neighborhoods | Narrow side streets, attached homes, small yards, churches and local stores | Moderate loot, recruitable residents, manageable building-to-building travel |
| Suburban edge | Detached homes, driveways, cul-de-sacs, sheds, community gardens | Beds, storage, modest household loot, more space for farms and defenses |
| Green corridors and parks | Connected parks, sports grounds, allotments, drainage/rail greenways | Farm conversion, foraging, tree growth, open sightlines, dangerous crossings |
| Industrial/service edge | Workshops, depots, warehouses, utility yards and rail/service roads | Materials and repair resources, difficult defended sites, faction production |
| Woodland fringe | Tree stands, clearings, tracks, rocks and water features | Renewable firewood and construction timber, hunting/foraging potential, distant shelters |

Districts should interleave rather than form hard rectangular bands. A park can touch row houses and commercial avenues; an industrial service road can run behind a residential district. A few clear arterial roads connect neighborhoods and make navigation legible from the overhead map.

## World and simulation contract

- Define neighborhood, block, terrain, road, building, entrance, and resource identities in a versioned world descriptor owned by `src/z-core`.
- Keep movement, walkability, occupancy, line of sight, doors, walls, and building entry consistent in the same authoritative grid. Actors occupy cell centers; rendering may decorate but cannot change these rules.
- Use stable IDs for existing Ash Market blocks and buildings. Add new authored districts without renumbering old save references.
- Preserve deterministic generation of population, loot, and outbreak pressure from world ID, descriptor version, and seed. Keep the opening route, initial supplies, and recruit/tutorial beats reachable.
- Keep the existing 5x5 Ash Market fixture available for compatibility and routine simulation checks as required by `AGENTS.md`.
- Introduce expanded dimensions and persisted terrain through an explicit save schema migration. Do not silently move survivors or discard old saves.

## Build sequence

1. **Retire dead-end map generation:** remove the location/query UI and permissions while keeping the bundled scenario fully playable. This is the current feature branch.
2. **Shared map descriptor:** define neighborhood/terrain/block/building records and stable IDs in `z-core`, with compact synthetic fixtures and migration boundaries.
3. **Playable neighborhood strip:** connect Ash Market to one mixed-use district, a row-house area, a park, and a small suburban edge. Prove route and occupancy rules before adding visual density.
4. **Useful destinations:** add specialty buildings and resource profiles through the existing loot/job model. Add variety in footprints, entrances, heights, yards, and street furniture.
5. **Full urban-to-suburban map:** broaden the connected district, add green corridors and a service/industrial edge, then tune rival and infected expansion against the larger topology.
6. **Visual pass:** add modular low-poly building families, surface materials, trees, parked cars, signage, fences, and neighborhood color cues. Use height and roof silhouettes to make navigation readable without putting walls around every block.

## Acceptance criteria

- The player can continuously travel from Ash Market through at least two visually distinct neighborhoods to a suburban/wooded edge.
- Residential streets visibly contain homes and yards; commercial streets contain loot destinations; industrial areas have repair/material uses; parks have farm and resource value.
- Streets and paths stay connected, doors lead to the correct interiors, and actor movement agrees with rendered obstacles.
- No decorative building, fence, vegetation prop, or road marking silently adds a second collision rule in Godot.
- Repeated runs with the same world/version/seed produce the same topology and initial simulation state.
- Existing 5x5 Ash Market fixture and old save compatibility have explicit migration coverage before the production map is enlarged.
- Low-end Android can render the map at the supported frame budget with a reduced scenery profile and unchanged simulation outcomes.

## Deferred ideas

External GIS can remain a separate research tool for inspiration or later offline authoring, but runtime device location and map downloads are out of the campaign plan. Any future imported asset must be reviewed for provenance, accuracy, licensing, and conversion into the same authored simulation contract before it ships.
