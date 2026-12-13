# Barcelona-inspired procedural district

## Research reference

Use Barcelona's Eixample and Ildefons Cerdà's 1859 expansion plan as a visual and spatial reference, rather than treating the prototype as an exact Barcelona map. The official Barcelona history museum hosts a scan of Cerdà's plan. Barcelona's CartoBCN portal is the municipal cartography and spatial-data reference. The city also publishes block-level urban data.

- [Cerdà's 1859 expansion plan, Barcelona History Museum](https://www.barcelona.cat/museuhistoria/sites/default/files/cerda_cast.pdf#page=109)
- [CartoBCN municipal map portal](https://w20.bcn.cat/cartobcn/default.aspx?lang=en)
- [Barcelona urban data for city blocks](https://datos.gob.es/en/catalogo/l01080193-datos-urbanisticos-de-las-manzanas-de-la-ciudad-de-barcelona)
- [Barcelona Tourism overview of the Eixample](https://www.barcelonaturisme.com/wv3/en/page/19/eixample.html)
- [CCCB on Cerdà and the future of Barcelona](https://www.cccb.org/en/w/exhibitions/cerda-and-the-barcelona-of-the-future)

The characteristic planning module repeats a square block about 113 metres across, with streets about 20 metres wide and clipped corners that widen intersections. The original plan also envisioned open interior block space. The current city has filled much of that space, so the game uses courtyards as a deliberate gameplay and visual motif, not a claim that every present-day block retains the original plan.

## Prototype translation

The existing 25-block game stays a compact, fictional, square-grid simulation. The current change adds repeated cut-back intersection markings and a small planted courtyard to its existing block art. This captures the recognizable rhythm and gives each block useful visual landmarks without claiming accurate scale or geography.

Next map work should replace this hand-built fixture incrementally. A converter should ingest municipal or OpenStreetMap geometry offline, project it to local metric coordinates, preserve block/building identities, infer walkable entrances, and record data provenance and attribution. Random planet locations should be sampled from a selected, validated dataset rather than generated as arbitrary coordinates, which can land in water or inaccessible areas.
