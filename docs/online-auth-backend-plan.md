# Online identity and shared-world backend plan

## Product rules

- The campaign remains playable as a guest and offline. Login is optional and never gates authored scenarios or local saves.
- Account identity lives in the platform adapter. `z-core` receives stable game IDs and validated commands; it never handles email, passwords, OAuth tokens, GPS, or backend SDK objects.
- A login identifies a person. It does not grant authority over survivors, inventory, loot, combat, trades, or territory. A C++ city server owns those state changes and validates every command.
- Treat the exact home location as sensitive. The shared campaign uses an explicit city/shard selection and coarse region; never upload continuous or background GPS.
- For Android, evaluate an optional Google account provider through the identity adapter; keep provider tokens out of simulation state and local save files. Do not make a Google account a prerequisite for the paid offline campaign. Provider choice and Play Console release requirements are a release-time verification item, not an assumption embedded in the core.

## Backend choice

Start with **Supabase Auth and PostgreSQL** for the first private city-shard prototype. Z-Day's relationships are naturally relational: players belong to city shards and factions; territories connect to supply networks; alliances, wars, and trade routes involve multiple durable records. Postgres transactions and constraints are a good fit for those records. Supabase Auth integrates with Postgres Row Level Security, and Realtime authorization can use RLS policies for presence or notifications ([Auth architecture](https://supabase.com/docs/guides/auth/architecture), [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security), [Realtime authorization](https://supabase.com/docs/guides/realtime/authorization)).

Keep the multiplayer simulation outside Supabase Realtime. Do not send 20 Hz unit updates through database changefeeds. A dedicated C++ server runs the deterministic core, owns shard ticks, and persists checkpoints/events to Postgres. Realtime may announce a friend invitation, shard status, or trade offer after authorization; the server still validates the action.

Firebase is a valid alternative if account-provider coverage and managed client integration outweigh relational query needs. Firebase Authentication can identify users to Cloud Firestore Security Rules, and those rules can authorize user-scoped documents ([Firestore rules](https://firebase.google.com/docs/firestore/security/get-started), [Authentication conditions](https://firebase.google.com/docs/firestore/security/rules-conditions)). The same server-authority rule applies: clients may not write simulation snapshots or faction resources. Firestore's document model would need explicit consistency and denormalization rules for cross-faction diplomacy, shard membership, and trade settlement.

Re-evaluate both choices after a small prototype has measured authentication integration on Godot Android/PC, server token verification, reconnect behavior, data export/deletion, expected shard write volume, and operating cost. Do not commit vendor credentials or a service-role key to the client or repository.

## Proposed data boundaries

| Data | Owner | Client access |
| --- | --- | --- |
| Auth provider identity | Supabase Auth (or Firebase Auth) | Sign in, sign out, refresh token through a thin adapter |
| Public player profile | Backend profile table keyed by auth user ID | Read; edit only approved display fields under RLS |
| City shard metadata | Authoritative game service | Read discovered/eligible shards; request membership through server |
| Shard membership, faction, survivor roster, territory, resources | C++ shard server | Snapshot/event read; mutations only as validated commands |
| Diplomacy, alliances, war declarations, trade contracts/routes | C++ shard server with durable Postgres records | Submit proposals; server checks membership, relation, resources, and version |
| City geometry | Versioned authored world bundle | Read the supported world descriptor for that shard; review content licensing before distribution |
| Local campaign save | Device `user://` storage | Remains available without account or network |

Candidate relational records are `profiles`, `city_shards`, `shard_memberships`, `faction_memberships`, `world_checkpoints`, `command_events`, `diplomacy_proposals`, and `trade_contracts`. Use immutable command IDs for duplicate suppression and record the accepted simulation tick and rules/content version. Snapshots are recovery points; the event log is the audit and replay trail. Store unique indexes and foreign keys for ownership and membership. Define RLS policies before exposing any table through a client API.

## Delivery phases

1. **Offline identity seam:** define `IIdentityProvider` and `IOnlineCampaign` boundaries outside `z-core`; stub them with a guest identity. Keep local save slots independent. Add opt-in account linking (including an evaluated Google provider for Android) only after local saves can be exported and restored safely.
2. **Supabase staging proof:** create a separate staging project, configure one sign-in provider, create a profile on first login, and test account deletion. Clients use only publishable project configuration. RLS denies all profile access by default and then permits the authenticated owner to read/update an allowlisted profile.
3. **Authoritative shard proof:** deploy the portable C++ core in a long-running service. Validate the Supabase JWT at connection, derive user ID from the verified token, then authorize shard membership server-side. Client commands carry shard ID, entity ID, expected tick, command ID, and bounded intent; they never supply authoritative HP, item counts, or ownership.
4. **Private co-op:** invite-only test with a small player cap, checkpoints, reconnect, duplicate/stale command handling, and restore drills. Keep combat/AI tick traffic on the game transport; persist state changes and periodic checkpoints through the server.
5. **Persistent factions and city trade:** add server-owned invitations, faction membership, diplomacy, alliances, wars, and resource contracts. Cross-city routes settle in scheduled server events with bounded transfer amounts and explicit fees/risk; do not simulate a physical convoy across every intervening world cell.
6. **Public MMO gate:** only after moderation, reports, rate limits, abuse recovery, retention/deletion, capacity, cost, backups, and incident response are staffed and tested. Introduce city discovery region-by-region, with opt-in coarse city selection and no public player home coordinates.

## Acceptance gates

- Guest campaign and local saves still work with no backend configured or reachable.
- Tokens are verified by the game server; expiry, refresh, invalid signature, disabled account, and deletion are handled.
- RLS/security-rule tests cover anonymous, owner, other-user, and server-only access. No privileged server key appears in an APK, Web export, save, or log.
- Two clients cannot claim the same one-time loot or territory from stale snapshots. Server replay gives the same canonical state for the same seed and accepted command log.
- Reconnect restores the same survivors, faction relations, territory, and trade state after server restart.
- Users can unlink/delete accounts and request export/deletion according to the retention policy. Online account removal does not corrupt local campaigns.
- Load tests record tick time, database writes per shard, active connections, storage growth, and cost at target population before public release.
