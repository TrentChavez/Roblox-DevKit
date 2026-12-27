# Security model and caveats

Implemented protections:

- Reject unknown routes, malformed scalars, extra arguments and unexpected fields.
- Global and action-specific token buckets keyed by engine-provided Player.UserId.
- Server-owned attack definitions, cooldowns, combo, stamina, inventory and quest rewards.
- Only tagged NPCs are combat targets by default, with distance, forward-facing checks and a line-of-sight ray.
- A server snapshot is addressed only to its owner.
- Save transforms refuse mismatched/expired owners and future versions.
- No dynamic remote numeric requires, loadstring, API secrets, runtime packages, or supplied asset IDs.

**Not a complete anti-cheat system:** Roblox character movement is generally client-owned. WalkSpeed from the server and range checks do not prove the player legitimately reached a location. Add authoritative movement validation, teleport/velocity plausibility, protected-zone rules and telemetry to match your game; do not use naive movement checks to automatically ban players. Consider lag, accessibility, and network jitter.

**Combat:** The sample's single-target server query excludes player characters and caps overlapping parts. Near walls, fast movement, high target density or custom hitboxes can create false negatives. Blocking is a state/damage primitive; the sample targets do not attack players. A real PvP or PvE game needs teams, target permissions, lag compensation, attack animations and verified incoming-damage logic.

**Trading:** Inventory.trade is all-or-nothing in process memory, not transactional across player DataStores or server failures. Do not expose it over remotes without a separately designed consent, transaction ledger, rollback/reconciliation and dupe-prevention protocol. Demo has no client trade route.

**Persistence:** Test a separate private experience before enabling API access or persistence. DataStore failure, stale leases, simultaneous joins, budget exhaustion or shutdown deadlines can cause data loss. Backups, migration policies, retry/error telemetry and operational monitoring are necessary before production.

**Audio:** Do not use IDs unless you own or are authorized to use the asset and your experience has permission. No IDs or recordings ship here.

References (API behavior and security guidance; no source code copied):
- https://create.roblox.com/docs/scripting/security/client-server-boundary
- https://create.roblox.com/docs/scripting/security/security-tactics
- https://create.roblox.com/docs/cloud-services/data-stores
- https://rojo.space/docs/v7/project-format/
