# Architecture and integration

The demo uses three layers:

1. Shared pure modules contain deterministic algorithms and data transitions. They may run offline with Luau or inside Roblox.
2. Server adapters connect domain logic to player identity, RemoteEvents, world queries, DataStoreService and engine lifecycle.
3. Client adapters translate intent into requests and server updates into UI/FX.

Core modules do not automatically set up state, events, or global services. Copy Core modules into a corresponding folder or merge the Rojo mapping for src/Shared into your existing project. Maintain the MIT notice.

To integrate the server adapters, copy just the modules you need and their dependencies. Network, ProfileStore and gameplay services are instantiated explicitly by the composition root; don't copy both init scripts into a large existing game without reviewing names, lifecycle and movement ownership. Service cleanup is intended for one lifetime per server. Register routes once, before accepting gameplay.

## Threat boundaries

A RemoteEvent is a request, not an instruction. Player identity comes from the engine, never the payload. A schema limits accepted fields but does not establish game-state permissions. Always use session state and server-derived information for decisions. Critical state stays server-side; shared code and config are visible to clients.

The network rate limiter is per player and per route, plus a per-player aggregate. It cannot bound platform-level transport load or every server-wide attack. Routes should not yield; add server-wide budgets and queues where needed.

## Profiles

Data schema v1: data.version, coins, inventory.items, inventory.equipped, quests. Profile envelope owner and leaseUntil prevent a second live session from overwriting actively leased data in the pure transform. All stored fields are reconstructed from whitelists on load and snapshot, and a future version is refused.

The DataStore adapter uses a unique session owner and UpdateAsync, 180s lease, and 45s autosaves. Failed load is fail-closed rather than silently creating a replacement save. Leases are checked again before accesses/saves. DataStore availability, clock differences, callback execution and shutdown are external constraints; private-experience validation is required. Demo persistence is disabled by a flag even if not in Studio.

## Extending a service

- Put pure game rules in Core with typed state and injected clocks.
- Add test cases for lower/upper boundaries, nil/NaN and repeated requests.
- Require pure logic from the server adapter.
- Validate intent schema, then permission and current state; never rely on client-side UI/cooldowns.
- Establish and document ownership/cleanup of all connections, tasks, Instances and remotes.
- Run the CLI checks and Studio integration checklist.
