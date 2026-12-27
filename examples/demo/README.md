# Training arena example

The root default.project.json is a complete demo project; the source composition is src/Server/init.server.luau and src/Client/init.client.luau. Build using the instructions in the root README.

## Use individual modules

In a custom server ModuleScript with the Shared folder synchronized:

```luau
--!strict
local Shared = game:GetService("ReplicatedStorage").DevKit
local Inventory = require(Shared.Core.Inventory)
local Quest = require(Shared.Core.Quest)

local catalog: Inventory.Catalog = {
    potion = {stack = 10},
    sword = {stack = 1, slot = "weapon"},
}
local inventory = Inventory.new()
assert(Inventory.add(inventory, catalog, "sword", 1))
assert(Inventory.equip(inventory, catalog, "sword"))

local definitions: Quest.Catalog = {collect = {event = "collect", target = 3, reward = 20}}
local playerQuestState: Quest.State = {}
Quest.start(playerQuestState, definitions, "collect")
-- Call only after server-confirmed item pickup, not arbitrary client event.
Quest.advance(playerQuestState, definitions, "collect", 1)
```

To build a deterministic maze in a server script when World is installed:

```luau
local maze = World.maze(workspace, Vector3.new(0, 0, 0), 8, 6, 1234)
-- Clean up when no longer needed:
maze:Destroy()
```

To add custom NPC behavior, import NPC and pass an existing developer-owned unanchored rig to NPC.follow(rig, 60). The follower is intentionally not attached to the stationary target demonstration.

Use your own artwork, animations and sounds with verified rights. There is nothing to import from the Roblox marketplace for this demo.
