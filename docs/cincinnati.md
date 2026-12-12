# Downtown Cincinnati map pilot

Start with the blocks around Fountain Square. Use [Geofabrik's Ohio OpenStreetMap extract](https://download.geofabrik.de/north-america/us/ohio.html) for both streets and buildings so the first converter handles one source and one revision. The [CAGIS hub](https://data-cagisportal.opendata.arcgis.com/) and [quarterly GIS archive](https://cagis.org/Opendata/Quarterly_GIS_Data/) are options for local cross-checks. Check individual layer dates, coverage, units and redistribution terms before incorporating any local data. No CAGIS layer has been cleared for inclusion.

## Proposed extraction trial

Run on a development machine with curl, sha256sum and [Osmium Tool](https://docs.osmcode.org/osmium/latest/osmium-extract.html). These commands are a research recipe, pending a live import. The box uses west, south, east, north in degrees. It is a working buffer, not an official neighborhood boundary.

```sh
mkdir -p _build/maps
cd _build/maps
curl -fL https://download.geofabrik.de/north-america/us/ohio-latest.osm.pbf -o ohio.osm.pbf
sha256sum ohio.osm.pbf > source.sha256
osmium fileinfo ohio.osm.pbf > source.txt
osmium --version >> source.txt
osmium extract -s smart --bbox=-84.520,39.096,-84.505,39.107 ohio.osm.pbf -o downtown.osm.pbf
osmium check-refs downtown.osm.pbf
```

Archive the input by hash outside Git before repeating. The latest URL changes. Pin the snapshot, converter revision and parameters in a manifest. Smart extraction helps retain multipolygons. Verify rings and missing relation members separately. Crop after assembly. A later cross-river district needs Kentucky coverage as well.

## Convert offline, generate meshes at runtime

1. Assemble building ways and multipolygons with holes. Preserve source type and ID. Start with whole buildings to avoid rendering both parent outlines and building parts. Parse height units, then try levels times 3.2 m, then a fixed two-story fallback. Record how many heights were inferred.
2. Project WGS84 coordinates to UTM zone 16N (EPSG 32616). Subtract a pinned northwest origin, invert northing for Godot Z and round to integer centimeters. Keep source polygons and a separate navigation grid. Trial a 2 m cell and measure alley closures before choosing a final resolution.
3. Buffer road centerlines by tagged widths or a versioned road class table. Handle pedestrian plazas, access restrictions and sidewalks explicitly. Split at real junctions and preserve bridge and tunnel levels. Flag unsupported crossings. Derive blocks from closed street faces.
4. Clip one complete block with surrounding sidewalks. Rasterize occupied cells, snap entrances to accessible neighbors and flood-fill from shelter to supplies. Store fictional encounters as a separate overlay. Use sorted IDs and a stable origin so repeated conversion produces identical bytes.
5. Feed both simulation and rendering from the validated district. Replace the prototype's fixed 16 × 12 arrays before scaling. Batch geometry by material and chunk. Never download data in the play loop.

## Acceptance and distribution

Compare the plaza and surrounding intersections to the source. Report invalid polygons, missing heights, disconnected paths, file size, peak memory and import time. Require identical hashes on two conversions and a playable route around each test building. Keep Ash Market available for regression tests.

Display © OpenStreetMap contributors with the [copyright and ODbL notice](https://www.openstreetmap.org/copyright) in the map UI and include source, attribution and license information with the pack. Review the [ODbL](https://opendatacommons.org/licenses/odbl/1-0/) provisions for public use of derivative databases and produced works. Plan to publish the derived database under ODbL with a downloadable copy. Keep the data license distinct from the code license.
