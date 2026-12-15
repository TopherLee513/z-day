# Z-Day

Z-Day is a single-player zombie survival campaign about keeping a small community alive while reclaiming a city. The player directly controls one survivor at a time. Companions, residents, and rival groups act on their own; the player chooses who to take into the field, which people and facilities to staff at home, and which territory to secure next.

## Campaign loop

1. Scout nearby streets, parks, homes, and businesses for survivors, food, medicine, tools, and building materials.
2. Bring supplies home, treat injuries, keep food production and winter heating staffed, and train people in work they are suited to.
3. Build a defensible refuge, rescue people, and expand into useful neighboring territory.
4. Negotiate, trade, cooperate, or fight with communities that are also growing and competing for safe land.
5. Choose when to relocate the community's headquarters as its population and territory change.

The simulation should make time, distance, fatigue, supplies, and local danger matter. A garden, clinic, workshop, and lookout compete for workers. Strong walls require trained carpenters. Parks can become farms; woods can supply renewable timber and fuel. Seasons change harvests and heating needs. Abandoning a headquarters leaves a real place behind that can be raided, occupied, or reclaimed.

## Design direction

- **Single-player first.** Barcelona-inspired Ash Market remains the authored default scenario and stays playable offline. City expansion is authored and deterministic; the unreliable location-based map generator has been retired.
- **One active survivor.** The player possesses one survivor at a time. A small field party follows orders and uses role-aware AI; controlled territory and housing set the community's population limit. This replaces the prototype's RTS-style direct selection of the whole roster as the long-term control model.
- **Readable low-poly 3D.** Favor clear silhouettes, distinct survivor clothing, legible buildings, parks, woods, weather, and seasonal color changes over high polygon counts or dense interface overlays. Keep detailed statistics in focused panels.
- **Living communities.** The player and rival groups recruit, train, work, defend, build, relocate, form alliances, and contest resources. Factions must be able to progress without the player watching them.
- **Paid offline release first.** The proposed mobile release is a one-time paid campaign. Login is optional and supports online identity only; it must never gate the campaign or local saves. Keep online services out of `z-core`.
- **Online later.** Start with invite-only city-shard co-op after deterministic saves, replay, server authority, moderation, account deletion, and hosting costs are proven. Do not promise a planet-scale MMO before those gates pass.

## World structure

Ash Market is currently a 5 by 5 grid of compact city blocks. The next world-generation revision should add a larger connected area with an urban core, residential parks, commercial and industrial districts, and open grass and woodland edges. Tree stands regrow on a deterministic schedule and support separate firewood and construction-material budgets. Residential parks can be converted into farm plots at a cost to public green space. Real-world map geometry remains an optional starting layout, not a requirement for a playable world.

See [ROADMAP.md](ROADMAP.md) for sequencing and [MILESTONE.md](MILESTONE.md) for release acceptance criteria.
