# Location-aware world design

## Player flow

1. Barcelona / Ash Market remains the bundled default and works offline. The player chooses **Build current city** only when creating an optional local world; explain that the game will use a one-time foreground location to find nearby map features.
2. Request approximate foreground location only after that action. Coarse location is sufficient for selecting a nearby map area; do not request fine or background location unless a later feature proves it necessary. A manual city/coordinate picker and the synthetic Ash Market remain available if permission is declined or location services fail.
3. Show the estimated area and the map-data source before fetching. Fetch only a fixed, bounded neighborhood around the chosen center. Let the player recenter or choose a nearby/manual area before committing it to a campaign.
4. Download roads, building footprints, parks, woodland, grass/open land, and selected public land-use/amenity features, validate and convert them, then save a compact local map chunk. The simulation generates its seed-specific survivors, infected, loot, and factions from that chunk. When a provider has no vegetation geometry, use deterministic synthetic grass and tree stands, marked as generated rather than sourced features.
5. Reuse the cached chunk offline. A save slot references the normalized chunk by stable ID and content hash; it does not duplicate the chunk. Never poll location during play, upload a location history, or put raw GPS coordinates into simulation saves or telemetry.

Precise location makes a small neighborhood align better with the player's surroundings. Approximate access should still work by shifting/expanding the playable selection to fit its accuracy. Display the uncertainty and let the player adjust the area rather than pretending the device knows an exact point.

## Technical boundaries

- Android location belongs in a small Godot Android plugin/bridge, with a stable GDScript provider interface and a mock provider for editor tests. Keep permission and lifecycle behavior out of `z-core`.
- Use Android foreground permission only, requested from the player's button action. Do not add background location permissions. The Android platform allows users to grant approximate access even when precise access is requested, so both outcomes must work.
- Map retrieval belongs in the Godot client or a deliberately chosen map-data service. Keep it separate from the deterministic simulation. Validate HTTP status, payload size, response schema, coordinate range, feature count, geometry closure, and timeout before conversion.
- The geodata converter outputs stable IDs, local metric coordinates, roads, building polygons, entrances where inferable, terrain/park/woodland polygons, map-feature tags, source revision/date, projection, units, attribution, and fallback markers. Runtime simulation consumes this normalized chunk and a seed.
- Keep map chunks bounded and versioned. Enforce a cache budget and explicit refresh action. Avoid downloading map tiles: the game needs vector features for its own city geometry, not rendered basemap imagery.
- If a bounded response exceeds the playable-content budget, prioritize named services and useful building types, then primary through residential roads, then ordinary buildings. Keep a stable ID tie-break, feature/vertex ceilings, and count skipped geometry; do not reject a useful extract just because it contains many minor buildings or paths.
- Tell players that their approximate bounding box is sent to the selected map-data provider. Store the bounded map extract in app-private storage; never collect a location history or send coordinates to gameplay telemetry.
- Add a legal/data credit in the generated map view/menu when the selected source is OpenStreetMap. Preserve source metadata in the cache and any exported map package.

## Data-source decision

OpenStreetMap is a useful global source for roads and building footprints, with completeness varying by place. Its public Overpass services are shared read-only endpoints, subject to instance-specific limits; cache requests and keep them small. Use Overpass only for a bounded prototype and local development. Before broad release, choose a provider with suitable service terms/availability or operate a data service from regional extracts. Do not treat the OSM editing API as a read-only map-download endpoint.

The first end-to-end location test should use downtown Cincinnati, with a repeatable offline extract as the test fixture. Validate the query shape and converted geometry from a fixture before making phone network calls. Keep Ash Market available as a deterministic fallback on every target.

## Delivery gates

- [x] Add a main-menu **Build current city** action, request approximate foreground location only after the tap, make one bounded OpenStreetMap feature request, validate its response, and cache the result locally with source attribution. Keep the Ash Market fallback visible when location or network access is unavailable.
- [ ] Use the fetched, validated map chunk to build a playable district. The current simulation still uses the fixed Ash Market grid; the menu reports this rather than implying the downloaded geometry is already playable.
- [x] Thin dense extracts deterministically, retaining major roads, named services, and useful building types before low-value buildings and footpaths; enforce input, feature, response, and geometry ceilings.
- [x] Show a local preview of cached roads and building footprints after a successful extraction, with feature counts and OpenStreetMap attribution.
- [ ] Add a platform-neutral location provider interface and editor mock.
- [ ] Implement a small Android foreground location plugin; verify coarse, precise, denied, and revoked permission paths on a device.
- [ ] Add the user-initiated area confirmation and bounded map fetch, with timeout, retry, cancellation, and fallback states.
- [ ] Build a reproducible OSM JSON-to-map-chunk converter and fixture validation for missing or malformed geometry.
- [ ] Add chunk caching, versioning, attribution display, and offline reload.
- [ ] Convert map chunks to traversable simulation cells without changing deterministic simulation rules; compare an imported Cincinnati chunk with the synthetic fixture.
- [ ] Profile generation, memory, and touch readability on target Android hardware before enabling larger areas.

## References

- [Android location permissions](https://developer.android.com/develop/sensors-and-location/location/permissions): foreground vs. background access and approximate vs. precise behavior.
- [Godot Android plugins](https://docs.godotengine.org/en/stable/tutorials/platform/android/android_plugin.html): supported integration route for Android-only functionality.
- [OpenStreetMap API and data alternatives](https://operations.osmfoundation.org/policies/api/): the editing API is not for read-only map extraction; use Overpass or extracts and respect service limits.
- [Overpass API instances and usage](https://wiki.openstreetmap.org/wiki/Overpass_API): public instances have their own capacity and usage policies.
- [OpenStreetMap attribution guidelines](https://osmfoundation.org/wiki/Licence/Attribution_Guidelines): credit and ODbL information should be visible to players of games using OSM data.
- [Archived PraxisMapper GPS plugin](https://github.com/PraxisMapper/GodotGPSPlugin): an example Godot plugin, archived September 8, 2026; not selected as a dependency.
