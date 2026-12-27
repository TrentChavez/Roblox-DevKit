# API reference

Version 0.1.0. Types are exported by individual modules. Core functions are synchronous and do not use the Roblox engine. State tables belong to their caller; keep economy and combat state in the server, not the replicated client.

## Core modules (`ReplicatedStorage.DevKit.Core`)

| Module | Main functions | Result and notes |
|---|---|---|
| RateLimiter | `new(capacity, refill, clock?)`, `:allow(key, cost?)`, `:clear(key)` | Token bucket per bounded caller-owned key; allow returns boolean. Refill measured per second. |
| Schema | `validate(shape, payload)`, `finite(value)` | Returns success and optional reason. Scalar fields only; shape accepts kind, min, max, integer, optional, choices. Unknown fields rejected. |
| Inventory | `new()`, `copy(state)`, `add(state, catalog, id, amount)`, `remove(state, id, amount)`, `equip(state, catalog, id)`, `trade(a, b, catalog, fromA, fromB)` | Mutations return booleans. Catalog entries define stack and optional slot. Trade accepts arrays of offers {id, amount}; no partial mutation on failure. Caller must handle consent/persistence. |
| Quest | `start(state,catalog,id)`, `advance(state,catalog,event,amount)`, `claim(state,catalog,id)` | Catalog: event, target, reward. Claim returns reward once or nil. |
| Combat | `new()`, `tryAttack(state, attack, now)`, `damage(raw, blocking, reduction)` | Attack definition: damage, cooldown, range. Returns strike or nil. Combo is a three-attack chain; third attack bonus is 35%. |
| Stamina | `new(max)`, `spend(state,cost)`, `tick(state,seconds,rate)` | Spend returns bool; tick clamps to [0,max], negative rate drains. |
| StateMachine | `new(initial,graph)`, `transition(state,target)` | State graph maps state to allowed next states. |
| Grid | `generate(width,height,seed)` | Returns cells with reciprocal passage maps. 1–64 dimensions. Connected acyclic maze. |
| Pool | `new(maximum, create, reset, dispose)`, `:acquire()`, `:release(value)`, `:destroy()` | Generic bounded object reuse. Callbacks must not throw or return the same object twice. |
| Cache | `new<<T>>(capacity,clock?)`, `put(state,key,value,ttl)`, `get(state,key)` | TTL in seconds. Refuses insertion when full; expired entries reclaimed. |
| Metrics | `record(state,name,value)`, `mean(state,name)` | Count, sum, min and max. Keep metric names bounded and developer-controlled. |
| Logger | `new(capacity,clock?)`, `write(state,level,message)`, `read(state)` | Fixed-size ring with chronological copies; log only sanitized data. |
| Profile | `new()`, `normalize(raw,items,quests)`, `acquire(raw,owner,now,leaseSeconds,items,quests)`, `save(raw,owner,now,leaseSeconds,data,release)` | Pure versioned data and lease transformations; nil cancels denied persistence writes. Envelopes use data, owner, leaseUntil. |

### Network shape example

```luau
--!strict
local shape = {
    id = {kind = "string", min = 1, max = 32},
    enabled = {kind = "boolean", optional = true},
}
-- Pass a typed shape or construct it inline at Network:register.
```

Server routes must check permission and context even after schema validation.

## Server services

Modules are children of `ServerScriptService.DevKitServer.Services` for the demo project. Their constructors assume a single server owner and use Roblox Instances, therefore are not CLI-runnable.

- **Network.new()** creates DevKitRemotes.Request and Response RemoteEvents. **:register(action, shape, burst, refill, handler)** registers a validated action. **:send(player, topic, data)** sends only to that player. **:destroy()** removes events/listeners. Handler must be short and non-yielding.
- **ProfileStore.new(persist?)** creates the memory or persistent adapter. **:load(player)**, **:get(player)**, **:save(player,release)**, **:release(player)** and **:shutdown()** implement its lifecycle. A missing profile means deny mutations; never assume load success. In production a failed final save can lose unsaved changes.
- **Progression.new(store,network)** registers snapshot/equip/claim. **:initialize(player)** initializes training, **:hit(player)** advances server-confirmed progression, **:publish(player)** publishes an owned snapshot.
- **CombatService.new(network,onHit)** registers attack/block. **:destroy()** clears its player state. Only CollectionService-tagged non-player models with Humanoid and HumanoidRootPart can receive damage.
- **Movement.new(network)** registers sprint/burst and monitors humanoid movement state. **:destroy()** disconnects its heartbeat and player listeners. A dash/slide is a short WalkSpeed boost, not a full physics movement controller.
- **World.demo(parent)** creates an original demo scene; **maze(parent,origin,width,height,seed)** builds simple maze walls (max 20×20); **terrain(parent,origin,size,seed)** builds tiles (max 24×24); **trainingTarget(parent,position)** builds a respawning target.
- **NPC.follow(model,radius)** returns a controller with `state` and `stop()`. Supply an unanchored rig; maximum radius 150 studs. It replans every 0.75 seconds and moves toward one waypoint. Not a crowd AI or combat system.
- **Diagnostics.start()** returns rolling heartbeat metric state, bounded logs, `stop()`.

## Client

- **HUD.new(playerGui,claimCallback)** returns GUI, `setStamina(value,max)`, `setProfile(data)`, `destroy()`.
- **Effects.hit(position,combo)** creates a short, capacity-bounded geometry flash. **Effects.shake(enabled)** is opt-in, off in the demo.
- **Audio.play(soundId, parent?, volume?)** accepts a developer-provided rbxassetid-format ID, optional BasePart for spatial audio and bounded volume. No sounds are bundled. The developer is responsible for authorization and licensing.

Client modules are presentation only. A client cannot award rewards, select damage values, or persist a profile.

## Network protocol (example)

Client fires `DevKitRemotes.Request:FireServer(action, payload)`. All payloads are scalar-field dictionaries; each request is globally and individually rate-limited.

| Action | Payload | Server decision |
|---|---|---|
| attack | {kind = "light" or "heavy"} | Alive, cooldown, blocking, cone/range, tag, ray obstruction |
| block | {active = boolean} | Alive character |
| sprint | {active = boolean} | Alive character, stamina applied server-side |
| burst | {mode = "dash" or "slide"} | Grounded, stamina and burst interval |
| snapshot | {} | Player's own loaded profile only |
| equip | {id = string} | Valid catalog item owned by caller |
| claim | {id = string} | Completed quest, not previously claimed, bounded balance |

Server responses are `profile`, `stamina`, `hit` and `burst`. No arbitrary client-selected target, currency amount, damage, item grant or other-user identifier is accepted.
